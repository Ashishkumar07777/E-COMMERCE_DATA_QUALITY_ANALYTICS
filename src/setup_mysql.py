import os
import pandas as pd
import pymysql
from sqlalchemy import create_engine, text

# UPDATE YOUR MYSQL PASSWORD HERE
DB_USER = "root"
DB_PASS = "A1s2h3i4s5h6"
DB_HOST = "localhost"
DB_PORT = 3306
DB_NAME = "olist_ecommerce"

CLEAN_DIR = r"data\cleaned"
SCHEMA_SQL = r"sql\01_create_schema.sql"
VIEWS_SQL  = r"sql\02_create_views.sql"


def run_sql_file(filepath, use_db=False):
    with open(filepath, "r", encoding="utf-8") as f:
        sql_text = f.read()

    conn = pymysql.connect(
        host=DB_HOST,
        port=DB_PORT,
        user=DB_USER,
        password=DB_PASS,
        database=DB_NAME if use_db else None,
        charset="utf8mb4",
    )
    try:
        with conn.cursor() as cur:
            lines = [line for line in sql_text.splitlines() if not line.strip().startswith("--")]
            cleaned_sql = "\n".join(lines)
            for stmt in cleaned_sql.split(";"):
                stmt = stmt.strip()
                if stmt:
                    cur.execute(stmt)
        conn.commit()
        print(f"Executed {filepath} successfully.")
    finally:
        conn.close()


# Step 1: Create Database & Tables
run_sql_file(SCHEMA_SQL, use_db=False)

# Step 2: Load Cleaned CSVs
engine = create_engine(
    f"mysql+pymysql://{DB_USER}:{DB_PASS}@{DB_HOST}:{DB_PORT}/{DB_NAME}?charset=utf8mb4"
)

load_plan = [
    ("geolocation", "geolocation_clean.csv", []),
    ("customers", "customers_clean.csv", []),
    ("sellers", "sellers_clean.csv", []),
    ("products", "products_clean.csv", []),
    ("orders", "orders_clean.csv", [
        "flag_missing_delivery_date", "flag_invalid_chronology",
        "flag_payment_mismatch", "flag_incomplete_month", "is_late_delivery"
    ]),
    ("order_items", "order_items_clean.csv", []),
    ("order_payments", "order_payments_clean.csv", []),
    ("order_reviews", "order_reviews_clean.csv", []),
    ("data_quality_audit_log", "data_quality_audit_log.csv", []),
]

for table_name, csv_file, bool_cols in load_plan:
    path = os.path.join(CLEAN_DIR, csv_file)
    df = pd.read_csv(path)

    for col in bool_cols:
        df[col] = df[col].fillna(False).astype(int)

    df.to_sql(
        name=table_name,
        con=engine,
        if_exists="append",
        index=False,
        chunksize=5000,
        method="multi",
    )
    print(f"Loaded {len(df):,} rows -> `{table_name}`")

# Step 3: Create BI Views
run_sql_file(VIEWS_SQL, use_db=True)

# Step 4: Verify Row Counts
print("\n=== MYSQL ROW COUNT VERIFICATION ===")
with engine.connect() as conn:
    for table_name, _, _ in load_plan:
        cnt = conn.execute(text(f"SELECT COUNT(*) FROM {table_name}")).scalar()
        print(f"{table_name:<25} {cnt:>10,}")

print("\nPhase 5 complete! MySQL database is ready.")