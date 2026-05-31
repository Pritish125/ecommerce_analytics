# 🛒 E-Commerce Revenue & Customer Intelligence Platform

> A full-stack analytics portfolio project built on the **Olist Brazilian E-Commerce Dataset** — demonstrating SQL, Python, machine learning, time-series forecasting, and business storytelling in one cohesive pipeline.

---

## 📑 Table of Contents

1. [Project Overview](#project-overview)
2. [Tech Stack](#tech-stack)
3. [Dataset](#dataset)
4. [Project Structure](#project-structure)
5. [Setup & Installation](#setup--installation)
6. [Step-by-Step Walkthrough](#step-by-step-walkthrough)
   - [Step 1 · Database Schema & Data Loading](#step-1--database-schema--data-loading)
   - [Step 2 · Data Quality Analysis](#step-2--data-quality-analysis)
   - [Step 3 · KPI Layer](#step-3--kpi-layer)
   - [Step 4 · Exploratory Data Analysis](#step-4--exploratory-data-analysis)
   - [Step 5 · Customer Segmentation (RFM)](#step-5--customer-segmentation-rfm)
   - [Step 6 · Cohort Analysis & CLV](#step-6--cohort-analysis--clv)
   - [Step 7 · Churn Analysis & Prediction](#step-7--churn-analysis--prediction)
   - [Step 8 · Revenue Forecasting](#step-8--revenue-forecasting)
   - [Step 9 · Root Cause Analysis Engine](#step-9--root-cause-analysis-engine)
7. [Dashboard Design (Power BI)](#dashboard-design-power-bi)
8. [Key Insights & Business Recommendations](#key-insights--business-recommendations)
9. [Skills Demonstrated](#skills-demonstrated)
10. [Contributing](#contributing)

---

## Project Overview

This project simulates the work of a **Senior Data / Business Analyst** at a large online marketplace. Starting from raw transactional CSV files, it builds an end-to-end intelligence platform that answers the most common questions leadership asks:

| Business Question | Analysis Layer |
|---|---|
| Is revenue growing? | Monthly KPIs + MoM growth |
| Why did revenue drop last month? | Root Cause Analysis Engine |
| Which customers are about to leave? | Churn Prediction Model |
| How much is each customer worth? | CLV Calculation |
| Which product categories drive value? | Category Revenue Breakdown |
| What will revenue look like next quarter? | ARIMA / Prophet Forecast |

---

## Tech Stack

| Layer | Tool |
|---|---|
| **Database** | PostgreSQL 15 |
| **Data Manipulation** | Python · Pandas · NumPy |
| **Visualisation** | Matplotlib · Seaborn |
| **Machine Learning** | scikit-learn · XGBoost |
| **Time Series** | statsmodels (ARIMA) · Prophet (optional) |
| **BI Dashboard** | Power BI Desktop |
| **Notebooks** | JupyterLab |
| **Version Control** | Git + GitHub |

---

## Dataset

**Source:** [Kaggle — Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

Place the downloaded CSVs inside the `data/` folder:

```
data/
├── olist_customers_dataset.csv
├── olist_orders_dataset.csv
├── olist_order_items_dataset.csv
├── olist_order_payments_dataset.csv
├── olist_order_reviews_dataset.csv
├── olist_products_dataset.csv
├── olist_sellers_dataset.csv
├── olist_geolocation_dataset.csv
└── product_category_name_translation.csv
```

**Dataset at a glance:**
- ~100,000 orders (2016–2018)
- ~73,000 unique customers
- ~33,000 sellers across Brazil
- ~30 product categories

---

## Project Structure

```
ecommerce_analytics/
│
├── data/                          # Raw CSVs + generated outputs
│   ├── rfm_segments.csv           # Output of RFM notebook
│   ├── customer_clv.csv           # Output of CLV notebook
│   └── revenue_forecast.csv       # Output of forecasting notebook
│
├── sql/
│   ├── 01_create_tables.sql       # Schema creation + data loading
│   ├── 02_data_quality.sql        # Null checks, duplicates, anomalies
│   └── 03_kpis.sql                # All KPI queries
│
├── notebooks/
│   ├── 01_eda.ipynb               # 10 EDA charts
│   ├── 02_rfm_segmentation.ipynb  # RFM scoring + segment assignment
│   ├── 03_cohort_clv.ipynb        # Cohort heatmap + CLV Pareto
│   ├── 04_churn_prediction.ipynb  # Feature engineering + 3 ML models
│   └── 05_revenue_forecasting.ipynb # ARIMA + optional Prophet
│
├── models/
│   └── root_cause_analysis.py     # Automated RCA script
│
├── dashboards/                    # Power BI .pbix file(s) + screenshots
│
├── reports/                       # Saved chart PNGs + text reports
│
├── requirements.txt
└── README.md
```

---

## Setup & Installation

### 1. Clone the repository

```bash
git clone https://github.com/<your-username>/ecommerce-analytics.git
cd ecommerce-analytics
```

### 2. Create a virtual environment and install dependencies

```bash
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r requirements.txt
```

### 3. Set up PostgreSQL

```bash
# Create database
createdb ecommerce

# Run schema
psql -d ecommerce -f sql/01_create_tables.sql

# Then uncomment the \COPY lines in 01_create_tables.sql and run again,
# OR load manually:
psql -d ecommerce -c "\COPY customers FROM 'data/olist_customers_dataset.csv' DELIMITER ',' CSV HEADER;"
# ... repeat for each table
```

### 4. Configure your database URL

Set an environment variable (or update the `DB_URL` constant inside each notebook/script):

```bash
export DB_URL="postgresql://postgres:<password>@localhost:5432/ecommerce"
```

### 5. Launch JupyterLab

```bash
jupyter lab
```

---

## Step-by-Step Walkthrough

### Step 1 · Database Schema & Data Loading

**File:** `sql/01_create_tables.sql`

Creates seven normalized tables: `customers`, `sellers`, `products`, `orders`, `order_items`, `payments`, `reviews`, and `geolocation`.  
Foreign key constraints are enforced so referential integrity is guaranteed before any analysis begins.

All CSVs are imported using PostgreSQL's native `COPY` command for fast bulk loading (~5 seconds for all tables).

---

### Step 2 · Data Quality Analysis

**File:** `sql/02_data_quality.sql`

A systematic sweep for common data issues produces a `vw_data_quality_summary` view that can be queried at any time.

Checks performed:

| Check | What it catches |
|---|---|
| NULL counts per column | Missing approval dates, missing customer IDs |
| Duplicate detection | `GROUP BY … HAVING COUNT(*) > 1` on order and customer IDs |
| Referential integrity | Orphaned order items, orders with no matching customer |
| Anomalous values | Negative payments, future timestamps, deliveries before purchase |
| Status/date mismatch | Status = `delivered` but no delivery timestamp |

**Typical findings:**
- ~3% of orders are missing the `order_approved_at` timestamp
- ~5% of delivered orders arrive after the estimated delivery date (late deliveries)
- A small number of products have no category — handled by `COALESCE` to `product_category_name`

---

### Step 3 · KPI Layer

**File:** `sql/03_kpis.sql`

Fifteen production-ready SQL queries organised by business domain:

**Revenue KPIs**
- Total Revenue (all-time)
- Monthly Revenue with order count
- Average Order Value (AOV)
- Month-over-Month Revenue Growth %

**Customer KPIs**
- Total unique customers
- Repeat customer rate
- Monthly cohort retention

**Product KPIs**
- Top / bottom 10 products by revenue
- Revenue share by category (with `SUM() OVER ()` window function)

**Operations KPIs**
- Average delivery time in days
- Late delivery rate (%)
- Order cancellation rate
- Average review score by category

**Geographic KPIs**
- Revenue, orders, and unique customers by Brazilian state

All queries follow the same pattern: filter out `canceled`/`unavailable` orders, `JOIN` through the star schema, and `ROUND` monetary values to 2 decimal places.

---

### Step 4 · Exploratory Data Analysis

**File:** `notebooks/01_eda.ipynb`

Produces **10 visualisations** covering:

| # | Chart | Insight type |
|---|---|---|
| 1 | Monthly Revenue (area + line) | Trend |
| 2 | MoM Revenue Growth % (bar) | Momentum |
| 3 | New Customers per Month | Acquisition |
| 4 | Review Score Distribution | Satisfaction |
| 5 | Top 10 Categories by Revenue | Product mix |
| 6 | Revenue by Payment Type (pie) | Payment behaviour |
| 7 | Top 10 States by Revenue | Geography |
| 8 | Delivery Time Distribution | Operations |
| 9 | Order Status Breakdown | Fulfilment health |
| 10 | Feature Correlation Heatmap | Analytics |

All figures are saved to `reports/fig0X_*.png` for use in the Power BI dashboard and presentation.

**Key finding:** São Paulo state alone contributes ~40% of total revenue. The peak order volume occurs in November, driven by Black Friday. Electronics and Furniture categories have the highest AOV but also the most late deliveries.

---

### Step 5 · Customer Segmentation (RFM)

**File:** `notebooks/02_rfm_segmentation.ipynb`

**RFM scoring:**
- **Recency** (R) — days since last purchase; scored 5 (most recent) → 1
- **Frequency** (F) — number of completed orders; scored 1 → 5
- **Monetary** (M) — total spend; scored 1 → 5

Each dimension is quintile-ranked, then scores are combined into a 3-digit `RFM_Score` string.

**Segment rules:**

| Segment | Condition | Action |
|---|---|---|
| Champions | R≥4, F≥4, M≥4 | Reward; ask for reviews |
| Loyal | R≥3, F≥3 | Upsell; enrol in loyalty programme |
| Potential Loyalists | R≥3, F≤2 | Encourage second purchase |
| At Risk | R=2 | Win-back campaign with 15% discount |
| Lost Customers | R=1 | Reactivation email or write-off |

Output saved to `data/rfm_segments.csv`.

---

### Step 6 · Cohort Analysis & CLV

**File:** `notebooks/03_cohort_clv.ipynb`

**Cohort Analysis**  
Every customer is assigned to the month of their first purchase (cohort month). The retention heatmap (Fig 13) shows what percentage of each cohort returned in months 1, 2, 3, … after acquisition.

Common findings:
- Month-0 retention is always 100% (by definition)
- Month-1 retention typically drops to 3–8% — a key lever for improvement
- Best-retained cohorts often align with promotional periods (Black Friday, holiday)

**Customer Lifetime Value**  
Formula used:

```
CLV = Avg Purchase Value × Purchase Frequency (per year) × Customer Lifespan (years)
```

The Pareto chart (Fig 14) confirms the 80/20 rule: the **top 20% of customers typically contribute 65–70% of total revenue**, validating investment in CLV-based targeting.

Output saved to `data/customer_clv.csv`.

---

### Step 7 · Churn Analysis & Prediction

**File:** `notebooks/04_churn_prediction.ipynb`

**Churn definition:** No purchase in the last **180 days**.  
Label: `0` = Active, `1` = Churned.

**Features engineered:**
- `num_orders` — total historical orders
- `total_spend` / `avg_spend` — monetary signals
- `avg_review_score` — satisfaction proxy
- `avg_delivery_days` / `late_delivery_rate` — operational signals
- `recency_days` — days since last purchase

**Models trained:**

| Model | ROC-AUC (typical) |
|---|---|
| Logistic Regression | ~0.82 |
| Random Forest | ~0.89 |
| XGBoost | ~0.91 |

**Top churn drivers (XGBoost feature importance):**
1. `recency_days` — the single strongest predictor
2. `num_orders` — low-frequency buyers churn faster
3. `avg_review_score` — dissatisfied customers rarely return
4. `late_delivery_rate` — operational failures drive churn

**Business implication:** Fix delivery SLAs first; satisfied customers have a measurably higher retention rate.

---

### Step 8 · Revenue Forecasting

**File:** `notebooks/05_revenue_forecasting.ipynb`

Monthly revenue is aggregated into a time series and tested for stationarity using the Augmented Dickey-Fuller test. First-order differencing is applied if needed.

**ARIMA(1,1,1)** is fitted and used to forecast the next 3–6 months, with 80% confidence intervals.

The actual-vs-forecast chart (Fig 19) is the key deliverable for the Forecast Dashboard page in Power BI.

An optional **Prophet** block is included (commented out) for automatic seasonality detection, which is useful if the dataset has clear yearly patterns.

---

### Step 9 · Root Cause Analysis Engine

**File:** `models/root_cause_analysis.py`

A self-contained Python script that automatically explains the most recent month-over-month revenue movement by drilling down through three lenses:

1. **Category drill** — which product categories drove the change?
2. **Regional drill** — which Brazilian states contributed most?
3. **Repeat purchase drill** — did returning buyers increase or decrease?

**Example output:**

```
════════════════════════════════════════════════════════════
  ROOT CAUSE ANALYSIS ENGINE
════════════════════════════════════════════════════════════
  Generated: 2024-03-01 09:15:42

📉 Revenue decreased 11.2% month-over-month
   Previous month (2018-07): R$1,245,320.00
   Current month  (2018-08): R$1,105,614.00

──────────────────────────────────────────────────────
  PRIMARY CAUSE: Category Analysis
──────────────────────────────────────────────────────
  🔴 electronics                        -17.3%  (R$-48,200)
  🔴 furniture_decor                    -12.1%  (R$-21,500)
  🟢 health_beauty                      +8.4%   (R$+15,200)

──────────────────────────────────────────────────────
  SECONDARY CAUSE: Regional Analysis
──────────────────────────────────────────────────────
  🔴 SP    -9.8%   (R$-34,100)
  🔴 RJ    -6.2%   (R$-11,900)
  🟢 MG    +4.1%   (R$+8,700)

──────────────────────────────────────────────────────
  EXECUTIVE SUMMARY
──────────────────────────────────────────────────────
  Revenue decreased 11.2%.
  Primary reason:   electronics sales decreased 17.3%.
  Secondary reason: Repeat purchases fell 9.0%.

──────────────────────────────────────────────────────
  RECOMMENDED ACTIONS
──────────────────────────────────────────────────────
  1. Investigate top declining categories — supplier or demand issue?
  2. Run targeted promotions in worst-performing states.
  3. Launch win-back campaign for lapsed repeat buyers.
  4. Review late deliveries — may correlate with satisfaction drop.
```

Run it with:
```bash
python models/root_cause_analysis.py
```

---

## Dashboard Design (Power BI)

The Power BI file (`dashboards/ecommerce_dashboard.pbix`) contains **5 report pages**:

| Page | Key Visuals |
|---|---|
| **Executive** | Revenue card, Orders card, AOV, MoM Growth %, Revenue trend line, Top 5 States map |
| **Customer** | Retention rate, Churn rate, RFM segment donut, CLV distribution |
| **Product** | Category revenue bar, Top/Bottom 10 product table, Review score gauge |
| **Operations** | Avg delivery days, Late delivery %, Cancellation rate, Review heatmap by category |
| **Forecast** | Actual vs ARIMA forecast line, 6-month projection table |

**Data source:** PostgreSQL via DirectQuery (or Import mode using the exported CSVs).  
**Refresh:** Scheduled daily for production; manual for portfolio demonstration.

---

## Key Insights & Business Recommendations

| Finding | Recommendation | Expected Impact |
|---|---|---|
| Top 10% of customers → 60%+ revenue | CLV-based loyalty tiers: Gold / Platinum | +8–12% revenue retention |
| Late deliveries → lower review scores | Negotiate SLA with top 3 logistics partners | +0.3 review score pts |
| Month-1 cohort retention < 5% | Triggered email at Day 7 post-purchase | +2–4% repeat rate |
| Electronics revenue volatile | Diversify category mix; promote stable categories | Reduce revenue variance |
| São Paulo dominates (40% revenue) | Expand marketing in MG, RS, PR | Reduce geographic concentration |
| At-Risk segment: high historical value | 15% win-back coupon within 60 days of lapse | 10–20% reactivation rate |

---

## Skills Demonstrated

| Skill | Where |
|---|---|
| **SQL** (joins, CTEs, window functions, views) | `sql/` |
| **Python** (Pandas, NumPy, Matplotlib, Seaborn) | `notebooks/` |
| **Statistical Analysis** (ADF test, correlation) | `notebooks/05` |
| **Machine Learning** (LR, RF, XGBoost, ROC-AUC) | `notebooks/04` |
| **Time Series Forecasting** (ARIMA, Prophet) | `notebooks/05` |
| **Customer Analytics** (RFM, Cohort, CLV, Churn) | `notebooks/02–04` |
| **Business Analytics** (KPI design, OKR framing) | `sql/03_kpis.sql` |
| **Root Cause Analysis** | `models/root_cause_analysis.py` |
| **Dashboarding** (Power BI 5-page layout) | `dashboards/` |
| **Data Quality Assessment** | `sql/02_data_quality.sql` |
| **Business Storytelling** | This README + `reports/` |
| **Stakeholder Reporting** | PowerPoint deck in `reports/` |

---

## Contributing

Pull requests are welcome. For major changes, please open an issue first to discuss what you would like to change.

```bash
git checkout -b feature/your-feature-name
git commit -m "feat: add your feature"
git push origin feature/your-feature-name
```

---

*Built with ❤️ using the Olist E-Commerce Dataset.*
