"""
Root Cause Analysis Engine
E-Commerce Revenue & Customer Intelligence Platform

Usage:
    python models/root_cause_analysis.py

Output:
    Prints a structured RCA report to stdout and saves to reports/rca_report.txt
"""

import pandas as pd
import numpy as np
from sqlalchemy import create_engine
from datetime import datetime
import os

DB_URL = os.getenv("DB_URL", "postgresql://postgres:admin123@localhost:5432/ecommerce")


# ─────────────────────────────────────────────────────────────
def get_engine():
    return create_engine(DB_URL)


def load_data(engine):
    orders    = pd.read_sql("SELECT * FROM orders", engine,
                            parse_dates=["order_purchase_timestamp"])
    payments  = pd.read_sql("SELECT * FROM payments", engine)
    customers = pd.read_sql("SELECT * FROM customers", engine)
    products  = pd.read_sql("SELECT * FROM products", engine)
    order_items = pd.read_sql("SELECT * FROM order_items", engine)
    translation = pd.read_sql("SELECT * FROM product_category_name_translation", engine)

    df = orders[orders["order_status"].isin(["delivered", "shipped"])].copy()
    df = df.merge(payments.groupby("order_id")["payment_value"].sum().reset_index(), on="order_id")
    df = df.merge(customers, on="customer_id")
    df["month"] = df["order_purchase_timestamp"].dt.to_period("M")

    oi = order_items.merge(products, on="product_id").merge(
        translation, on="product_category_name", how="left"
    )
    oi["category"] = oi["product_category_name_english"].fillna(oi["product_category_name"])
    oi = oi.merge(
        orders[["order_id", "order_purchase_timestamp", "order_status"]],
        on="order_id"
    )
    oi = oi[oi["order_status"].isin(["delivered", "shipped"])]
    oi["month"] = pd.to_datetime(oi["order_purchase_timestamp"]).dt.to_period("M")

    return df, oi


# ─────────────────────────────────────────────────────────────
def compute_monthly_revenue(df, oi):
    rev      = df.groupby("month")["payment_value"].sum()
    cat_rev  = oi.groupby(["month", "category"])["price"].sum().reset_index()
    state_rev = df.groupby(["month", "customer_state"])["payment_value"].sum().reset_index()
    repeat    = (
        df.groupby(["month", "customer_unique_id"])
          .size()
          .reset_index(name="orders")
          .query("orders > 1")
          .groupby("month")
          .size()
    )
    return rev, cat_rev, state_rev, repeat


# ─────────────────────────────────────────────────────────────
def detect_drop(rev_series, threshold=-0.05):
    """Return the two most recent months and the % change."""
    last_two = rev_series.tail(2)
    if len(last_two) < 2:
        return None, None, 0
    prev, curr = last_two.iloc[0], last_two.iloc[1]
    pct        = (curr - prev) / prev if prev else 0
    return last_two.index[-2], last_two.index[-1], pct


# ─────────────────────────────────────────────────────────────
def category_drill(cat_rev, prev_month, curr_month):
    prev = cat_rev[cat_rev["month"] == prev_month].set_index("category")["price"]
    curr = cat_rev[cat_rev["month"] == curr_month].set_index("category")["price"]
    both = pd.DataFrame({"prev": prev, "curr": curr}).dropna()
    both["change_pct"] = (both["curr"] - both["prev"]) / both["prev"] * 100
    both["abs_delta"]  = both["curr"] - both["prev"]
    return both.sort_values("abs_delta")


# ─────────────────────────────────────────────────────────────
def region_drill(state_rev, prev_month, curr_month):
    prev = state_rev[state_rev["month"] == prev_month].set_index("customer_state")["payment_value"]
    curr = state_rev[state_rev["month"] == curr_month].set_index("customer_state")["payment_value"]
    both = pd.DataFrame({"prev": prev, "curr": curr}).dropna()
    both["change_pct"] = (both["curr"] - both["prev"]) / both["prev"] * 100
    both["abs_delta"]  = both["curr"] - both["prev"]
    return both.sort_values("abs_delta")


# ─────────────────────────────────────────────────────────────
def repeat_purchase_drill(repeat, prev_month, curr_month):
    prev_val = repeat.get(prev_month, 0)
    curr_val = repeat.get(curr_month, 0)
    if prev_val == 0:
        return 0
    return (curr_val - prev_val) / prev_val * 100


# ─────────────────────────────────────────────────────────────
def generate_report(rev, cat_rev, state_rev, repeat):
    lines = []

    def h(text, char="═"):
        lines.append(char * 60)
        lines.append(f"  {text}")
        lines.append(char * 60)

    def sub(text):
        lines.append(f"\n{'─'*50}")
        lines.append(f"  {text}")
        lines.append("─" * 50)

    h("ROOT CAUSE ANALYSIS ENGINE")
    lines.append(f"  Generated: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    lines.append("")

    prev_month, curr_month, pct_change = detect_drop(rev)

    if prev_month is None:
        lines.append("⚠️  Insufficient data for analysis (need ≥ 2 months).")
        return "\n".join(lines)

    direction = "decreased" if pct_change < 0 else "increased"
    emoji     = "^^" if pct_change < 0 else "**"

    lines.append(f"{emoji} Revenue {direction} {abs(pct_change)*100:.1f}% month-over-month")
    lines.append(f"   Previous month ({prev_month}): R${rev[prev_month]:,.2f}")
    lines.append(f"   Current month  ({curr_month}): R${rev[curr_month]:,.2f}")
    lines.append("")

    # --- Category drill-down ---
    sub("PRIMARY CAUSE: Category Analysis")
    cat_delta = category_drill(cat_rev, prev_month, curr_month)
    worst_cats = cat_delta.head(3)
    for _, row in worst_cats.iterrows():
        marker = "RED" if row["change_pct"] < 0 else "GREEN"
        lines.append(f"  {marker} {row.name:<30}  {row['change_pct']:+.1f}%  (R${row['abs_delta']:+,.0f})")

    # --- Region drill-down ---
    sub("SECONDARY CAUSE: Regional Analysis")
    reg_delta = region_drill(state_rev, prev_month, curr_month)
    worst_regs = reg_delta.head(3)
    for _, row in worst_regs.iterrows():
        marker = "RED" if row["change_pct"] < 0 else "GREEN"
        lines.append(f"  {marker} State {row.name:<5}  {row['change_pct']:+.1f}%  (R${row['abs_delta']:+,.0f})")

    # --- Repeat purchase drill ---
    sub("TERTIARY CAUSE: Repeat Purchase Rate")
    repeat_change = repeat_purchase_drill(repeat, prev_month, curr_month)
    marker = "RED" if repeat_change < 0 else "GREEN"
    lines.append(f"  {marker} Repeat purchases: {repeat_change:+.1f}%")

    # --- Summary ---
    sub("EXECUTIVE SUMMARY")
    lines.append(f"  Revenue {direction} {abs(pct_change)*100:.1f}%.")
    if not worst_cats.empty:
        top_cat  = worst_cats.index[0]
        top_pct  = worst_cats.iloc[0]["change_pct"]
        lines.append(f"  Primary reason:   {top_cat} sales {direction} {abs(top_pct):.1f}%.")
    if repeat_change != 0:
        dir2 = "fell" if repeat_change < 0 else "rose"
        lines.append(f"  Secondary reason: Repeat purchases {dir2} {abs(repeat_change):.1f}%.")

    sub("RECOMMENDED ACTIONS")
    if pct_change < 0:
        lines.append("  1. Investigate top declining categories — supplier or demand issue?")
        lines.append("  2. Run targeted promotions in worst-performing states.")
        lines.append("  3. Launch win-back campaign for lapsed repeat buyers.")
        lines.append("  4. Review late deliveries — may correlate with satisfaction drop.")
    else:
        lines.append("  1. Scale marketing in top-performing categories and regions.")
        lines.append("  2. Ensure supply chain can support growing demand.")

    lines.append("\n" + "═" * 60)
    return "\n".join(lines)


# ─────────────────────────────────────────────────────────────
def main():
    print("Loading data...")
    engine = get_engine()
    df, oi = load_data(engine)

    print("Computing KPIs...")
    rev, cat_rev, state_rev, repeat = compute_monthly_revenue(df, oi)

    print("Generating report...\n")
    report = generate_report(rev, cat_rev, state_rev, repeat)
    print(report)

    os.makedirs("reports", exist_ok=True)
    with open("../reports/rca_report.txt", "w", encoding="utf-8") as f:
        f.write(report)
    print("\nReport saved to reports/rca_report.txt")


if __name__ == "__main__":
    main()
