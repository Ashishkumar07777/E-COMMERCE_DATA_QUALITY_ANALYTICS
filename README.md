E-Commerce Dataset Quality Checks and Business Analytics (Olist)
End-to-end data quality auditing, cleaning, relational database modeling, SQL business analysis, and BI data modeling on the Brazilian E-Commerce Public Dataset by Olist (~100k orders from 2016–2018).
Project Highlights
- Audited 9 raw relational CSV tables for completeness, uniqueness, referential integrity, timestamp chronology, and financial reconciliation before calculating business KPIs.
- Cleaned and standardized transaction, product, customer, seller, review, and geolocation datasets using Python & Pandas (Google Colab), adding non-destructive anomaly flags rather than silently dropping records.
- Designed a normalized MySQL 8.0 database (olist_ecommerce) with enforced foreign keys, indexes, and BI-ready Star Schema views.
- Executed SQL business analyses using CTEs and window functions (LAG(), NTILE(), SUM() OVER) across sales trends, customer repeat behavior, product categories, seller concentration, payment methods, and delivery delays.
- Designed a Power BI model with six single-direction relationships, 33 DAX measures and four report pages. The CSV benchmarks are verified. Desktop validation is pending.
Tech Stack
- Data Auditing & Cleaning: Python, Pandas, NumPy (Google Colab)
- Database & SQL Analytics: MySQL 8.0, SQLAlchemy, PyMySQL, CTEs & Window Functions
- BI Data Modeling: Power BI Desktop, Power Query, DAX (Phases 7–9)
- Workspace & Version Control: VS Code, Git, GitHub
Repository Structure
Ecommerce_Data_Quality_Analytics/
├── data/
│   ├── cleaned/                  # Cleaned & validated CSVs exported from Colab
│   └── powerbi_views/            # BI-ready MySQL view exports for Power BI
├── outputs/
│   └── sql_reports/              # 9 exported business analysis CSV reports
├── sql/
│   ├── 01_create_schema.sql      # MySQL DDL: tables, PKs, FKs, and indexes
│   ├── 02_create_views.sql       # Star Schema views (vw_fact_*, vw_dim_*)
│   └── 03_business_analysis.sql  # 9 analytical SQL queries (CTEs & window functions)
├── src/
│   ├── setup_mysql.py            # Creates DB, loads cleaned CSVs, builds views
│   ├── create_views.py           # Standalone script to refresh SQL views
│   ├── run_sql_analysis.py       # Executes 03_business_analysis.sql & exports CSVs
│   └── export_views_for_powerbi.py # Exports MySQL views for Power BI Import
├── powerbi/                      # Power BI project, queries, theme and DAX checks
└── README.md
Phase-by-Phase Execution (Phases 1–9)
Phase 1: Dataset Exploration & Understanding
Profiled all 9 raw Kaggle Olist datasets (olistbr/brazilian-ecommerce) to map primary/foreign keys and understand table granularity:
- orders (99,441 rows): 1 row per order (order_id)
- order_items (112,650 rows): 1 row per item within an order (order_id, order_item_id)
- order_payments (103,886 rows): 1 row per payment record/installment (order_id, payment_sequential)
- order_reviews (98,673 rows after 1:1 order deduplication): customer review scores and timestamps
- customers (99,441 rows): customer_id is generated per order; customer_unique_id identifies the actual customer
- sellers (3,095 rows): marketplace seller locations
- products (32,951 rows): product dimensions, weights, and categories
- geolocation (19,011 rows after deduplication): Brazilian zip prefix coordinates
Phase 2: Data Quality Assessment
Performed a pre-metric audit logging 11 structural and business-data issues into data_quality_audit_log.csv:
1. Geolocation Many-to-One Fan-out: Over 1M raw rows with multiple coordinates per zip prefix; joining directly multiplies order rows and inflates revenue.
2. Per-Order customer_id: Using customer_id instead of customer_unique_id undercounts repeat buyers.
3. Review Duplicates: Duplicate review_ids across multi-order reviews and multiple reviews per order_id.
4. Schema Typos & Untranslated Categories: product_name_lenght / product_description_lenght typos, null categories, and categories missing from the English translation table (e.g., pc_gamer).
5. Financial Discrepancies: Differences between SUM(price + freight_value) in order_items and SUM(payment_value) in order_payments.
6. Timestamp & Product Anomalies: Delivered orders with null order_delivered_customer_date, invalid timestamp chronology, and zero-weight products.
Phase 3: Data Cleaning (Python & Pandas)
Cleaned and standardized all tables in Google Colab:
- Parsed all order, shipping, and review timestamps to datetime and derived order_purchase_date for calendar joins.
- Fixed product column typos (_lenght -> _length), merged English category translations (including manual mappings for missing categories and "unknown" fallback), and imputed missing numeric dimensions/weights using category medians.
- Filtered out-of-Brazil coordinate outliers and aggregated geolocation to 1 row per zip code prefix using median lat/`lng` and mode city/state.
- Standardized city/state casing across customers and sellers and joined zip-level coordinates.
- Deduplicated order_reviews to the latest review per order_id to prevent revenue fan-out during joins.
Phase 4: Data Validation & Anomaly Detection
Verified data integrity using automated Python assert checks (primary key uniqueness, valid prices, non-null categories) and added non-destructive audit flags to orders:
- flag_missing_delivery_date: Orders marked delivered with null customer delivery timestamp.
- flag_invalid_chronology: Delivery or carrier timestamps preceding purchase timestamp.
- flag_payment_mismatch: Orders with item-vs-payment variance exceeding R$ 1.00.
- flag_incomplete_month: Partial boundary months (2016-09, 2016-10, 2018-09, 2018-10) flagged so MoM growth charts aren't distorted.
- Computed actual_delivery_days, delivery_delay_days, and is_late_delivery.
Phase 5: MySQL Database Design & Integration
Built the relational schema in MySQL 8.0 (sql/01_create_schema.sql) and automated ingestion via src/setup_mysql.py:
- Enforced utf8mb4, DECIMAL(10,2) currency precision, DATETIME/`DATE` types, PRIMARY KEYs, FOREIGN KEYs, and indexes on join keys.
- Loaded 569,139 total rows across 9 tables (orders, order_items, order_payments, order_reviews, customers, sellers, products, geolocation, data_quality_audit_log).
- Created 6 Star Schema BI views (sql/02_create_views.sql): vw_fact_orders, vw_fact_order_items, vw_fact_payments, vw_dim_customers, vw_dim_products, and vw_dim_sellers.
Phase 6: SQL Business Analysis
Executed 9 analytical queries (sql/03_business_analysis.sql via src/run_sql_analysis.py) and exported CSV summaries to outputs/sql_reports/:
1. 01_monthly_sales_trend — Monthly GMV, Orders, AOV, and MoM Growth % (LAG())
2. 02_order_status_funnel — Order lifecycle breakdown and canceled/unavailable GMV impact
3. 03_customer_repeat_rate — One-time vs. Repeat customer split (customer_unique_id) & LTV
4. 04_top_categories_performance — Top 15 categories by revenue, units, freight ratio, and review score
5. 05_delivery_delay_vs_reviews — Impact of delivery delay buckets on review score and 1-star rate
6. 06_state_logistics_bottlenecks — State-level delivery days, late rate %, and freight-to-price %
7. 07_seller_pareto_concentration — Top 10% sellers vs. remaining 90% revenue share (NTILE(10))
8. 08_payment_behavior_and_aov — Payment type split and average installments
9. 09_data_quality_anomaly_summary — Counts of all flagged data quality anomalies
Findings from the SQL exports
- Repeat buyers accounted for 3.00% of delivered-order customers and 5.60% of delivered GMV.
- The top 297 sellers (10% of the ranked sellers) generated 67.11% of item revenue.
- In SQL report 05, the on-time group averaged 4.15/5 with 7.74% one-star reviews. The severely late group averaged 1.72/5 with 69.04% one-star reviews. Phase 8 explains the different grouping used in Power BI.
Phase 7: Power BI data modelling
src/export_views_for_powerbi.py exports six MySQL views and the audit log to data/powerbi_views/. The seven Power Query scripts in powerbi/queries/ use Import mode. They preserve identifiers and ZIP prefixes as text, parse timestamps separately from dates, use fixed decimals for BRL amounts and store binary flags as whole numbers.
Table	Rows	Grain
vw_fact_orders	99,441	One order with at most one review
vw_fact_order_items	112,650	One item within an order
vw_fact_payments	103,886	One payment record within an order
vw_dim_customers	99,441	One order-specific customer ID
vw_dim_products	32,951	One product
vw_dim_sellers	3,095	One seller
data_quality_audit_log	11	One pre-cleaning audit check
Model relationships use single-direction filtering from the one side to the many side.
One side	Many side
dim_date[Date]	vw_fact_orders[order_purchase_date]
vw_dim_customers[customer_id]	vw_fact_orders[customer_id]
vw_fact_orders[order_id]	vw_fact_order_items[order_id]
vw_fact_orders[order_id]	vw_fact_payments[order_id]
vw_dim_products[product_id]	vw_fact_order_items[product_id]
vw_dim_sellers[seller_id]	vw_fact_order_items[seller_id]
An order with two items and three payment records would yield six rows if the detail tables were joined directly. The order header filters each detail table separately, preserving both totals. Product and seller filters reach item measures only. The disconnected audit log retains the original counts when report slicers change.

The marked date table dim_date covers 1 September 2016 through 31 October 2018. Month names sort by month number and year-month labels by a numeric month key. All trends use the purchase date.
Phase 8: DAX measures and KPI validation
The _Measures table groups 33 measures into five display folders. Definitions and formats are in powerbi/Formulas.dax. The figures below are independent CSV benchmarks for the full period with all slicers cleared.
Display folder	Calculation	Benchmark
Core Sales	Delivered item revenue + freight	R$13,221,498.11 + R$2,198,275.64 = R$15,419,773.75 GMV
Core Sales	Delivered GMV ÷ 96,478 delivered orders	R$159.83 per order
Time Intelligence	November 2017 GMV and trailing September–November GMV	R$1,153,364.20 and R$2,605,558.70
Customer Retention	Buyers with at least two delivered orders ÷ distinct delivered buyers in the selection, using customer_unique_id	2,801 of 93,358 (3.00%)
Logistics & Reviews	Delivered by the promised calendar date ÷ deliveries with known dates	89,936 of 96,470 (93.23%)
Logistics & Reviews	Average score and one-star share across 95,832 reviewed deliveries	4.16/5 and 9.76%
Data Quality & Anomalies	Distinct orders with payment, chronology or missing delivery flags	1,219 of 99,441 orders
Delivery definitions. The source timestamp flag counts 1,286 deliveries on the promised date as late. Its on-time rate is 91.89%. The dashboard compares calendar dates and excludes eight missing timestamps. The SQL report groups deliveries up to four days early with on-time deliveries, so its review scores are not directly comparable with the dashboard.
Power BI delivery bucket	Orders	Average score	One-star share
Early	88,644	4.29	6.59%
On promised date	1,292	4.03	8.52%
1–5 days late	2,770	2.99	33.61%
6–15 days late	2,539	1.74	68.50%
16+ days late	1,225	1.73	69.41%
The one-star share rose to 33.61% even for delays of one to five days. A useful next step is to compare carriers and destinations within this group before testing proactive delay notifications.
Phase 9: Interactive Power BI report
The editable project, powerbi/olist_dashboard.pbip, defines four pages with shared purchase-month and buyer-state slicers. The state-bar version works without Azure Maps permissions. Field assignments and visual positions are documented in powerbi/Layout.md.
Page	Business question	Visuals
Executive Sales Overview	When did delivered GMV peak?	KPI cards, monthly GMV and MoM growth, November 2017 Black Friday highlight, rolling three-month sales and payment mix
Product & Seller Performance	Which categories and sellers contribute the most revenue?	Top 10 categories, price versus freight scatter plot and cumulative seller revenue share
Logistics & Customer Experience	Where are deliveries slow, and how do ratings vary by delay?	Ranked state bars, delivery bucket comparison and state scorecard
Data Quality & Anomaly Monitor	Which exceptions need investigation?	Status distribution, anomaly cards and historical audit trail
Reading the report
- September–October 2016 and September–October 2018 have partial coverage. Check the warning table before interpreting month-over-month growth.
- The anomaly cards track 1,022 payment mismatches, 189 chronology flags and eight missing delivery timestamps. The status funnel shows independent outcomes, not sequential conversions.
- Hover over state bars to inspect freight burden and delivery volumes. The state scorecard compares calendar and timestamp definitions side by side.
How to Reproduce Locally
1. Clone & Set Up Environment:python -m venv venv
   venv\Scripts\activate
   pip install pandas sqlalchemy pymysql
2. Prepare Cleaned Data: Run the Colab cleaning notebook and place the 9 cleaned CSVs in data/cleaned/.
3. Load MySQL Database & Build Views: Update DB_PASS in src/setup_mysql.py and run:python src/setup_mysql.py
4. Run SQL Business Reports: Update DB_PASS in src/run_sql_analysis.py and run:python src/run_sql_analysis.py
5. Export Views for Power BI: Update DB_PASS in src/export_views_for_powerbi.py and run:python src/export_views_for_powerbi.py
6. Open the report. Keep the .Report and .SemanticModel folders beside powerbi/olist_dashboard.pbip. Open the project in Power BI Desktop. Under Transform data → Data source settings → Change Source, point each query to its local CSV, then select Refresh.
7. Apply the theme and validate. Select View → Themes → Browse for themes and choose powerbi/Olist.json. In DAX Query View, run powerbi/Validate.dax. Check all 23 results against the original snapshot. If the data changes, recalculate the benchmarks.
8. Test interactions. Select a buyer state and confirm that all four pages update while the audit log stays unchanged. Clear the slicers and verify the November 2017 GMV. Save the validated report as powerbi/olist_dashboard.pbix
