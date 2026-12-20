import pymysql

DB_PASS = "A1s2h3i4s5h6"  # <-- replace with your MySQL root password

with open(r"sql\02_create_views.sql", "r", encoding="utf-8") as f:
    sql = f.read()

conn = pymysql.connect(
    host="localhost",
    user="root",
    password=DB_PASS,
    database="olist_ecommerce",
    charset="utf8mb4",
)
with conn.cursor() as cur:
    for stmt in sql.split(";"):
        if stmt.strip():
            cur.execute(stmt)
conn.commit()
conn.close()
print("Views created successfully!")