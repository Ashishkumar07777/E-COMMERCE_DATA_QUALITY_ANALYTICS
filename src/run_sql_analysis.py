import os
import re
import pandas as pd
from sqlalchemy import create_engine, text

# Update with your MySQL password
DB_USER = "root"
DB_PASS = "A1s2h3i4s5h6"
DB_HOST = "localhost"
DB_PORT = 3306
DB_NAME = "olist_ecommerce"

SQL_FILE = r"sql\03_business_analysis.sql"
OUT_DIR = r"outputs\sql_reports"
os.makedirs(OUT_DIR, exist_ok=True)

engine = create_engine(
    f"mysql+pymysql://{DB_USER}:{DB_PASS}@{DB_HOST}:{DB_PORT}/{DB_NAME}?charset=utf8mb4"
)

with open(SQL_FILE, "r", encoding="utf-8") as f:
    content = f.read()

pattern = r"-- \[QUERY:\s*([a-zA-Z0-9_]+)\s*\](.*?)(?=-- \[QUERY:|\Z)"
matches = re.findall(pattern, content, flags=re.DOTALL)

pd.set_option("display.max_columns", None)
pd.set_option("display.width", 140)

for query_name, sql_block in matches:
    sql_clean = "\n".join(
        line for line in sql_block.splitlines() if not line.strip().startswith("--")
    ).strip().rstrip(";")

    with engine.connect() as conn:
        df = pd.read_sql(text(sql_clean), con=conn)

    csv_path = os.path.join(OUT_DIR, f"{query_name}.csv")
    df.to_csv(csv_path, index=False)

    print(f"\n{'=' * 80}")
    print(f"REPORT: {query_name}  ({len(df)} rows) -> saved to {csv_path}")
    print("=" * 80)
    print(df.to_string(index=False))

print("\nPhase 6 SQL Business Analysis complete!")