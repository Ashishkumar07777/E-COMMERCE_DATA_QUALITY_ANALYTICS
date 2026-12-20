import os
import pandas as pd
from sqlalchemy import URL, create_engine, text

DB_PASS = "YOUR_ACTUAL_PASSWORD"  # <-- replace with your exact password from run_sql_analysis.py
OUT_DIR = r"data\powerbi_views"
os.makedirs(OUT_DIR, exist_ok=True)

url = URL.create(
    drivername="mysql+pymysql",
    username="root",
    password="A1s2h3i4s5h6",
    host="localhost",
    port=3306,
    database="olist_ecommerce",
    query={"charset": "utf8mb4"},
)
engine = create_engine(url)

views = [
    "vw_fact_orders",
    "vw_fact_order_items",
    "vw_fact_payments",
    "vw_dim_customers",
    "vw_dim_products",
    "vw_dim_sellers",
    "data_quality_audit_log",
]

with engine.connect() as conn:
    for v in views:
        df = pd.read_sql(text(f"SELECT * FROM {v}"), con=conn)
        df.to_csv(os.path.join(OUT_DIR, f"{v}.csv"), index=False)
        print(f"Exported {v}.csv ({len(df):,} rows)")

print("\nReady for Power BI!")