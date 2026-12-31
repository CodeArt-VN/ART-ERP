---
name: run-sql-pymssql
description: Run SQL scripts using pymssql.
---

# Run SQL with pymssql

## Connection Strategy

All connections use credentials from `.env/sql.env`:

## Python Script Template

```python
import pymssql
import os

# Load base credentials from .env/sql.env
env_path = "/Users/hungvq/Documents/Projects/ART-ERP/.env/sql.env"
creds = {}
if os.path.exists(env_path):
    with open(env_path, 'r') as f:
        for line in f:
            line = line.strip()
            if '=' in line and not line.startswith('#'):
                k, v = line.split('=', 1)
                creds[k.strip()] = v.strip()

print(f"Server: {creds.get('DB_SERVER', '')}")
print(f"User: {creds.get('DB_USER', '')}")
# Password is hidden for security


# Available databases
databases = [db.strip() for db in creds.get('DB_NAME', '').split('|') if db.strip()]

if len(databases) > 1:
    print("\nAvailable databases:")
    for i, db in enumerate(databases, 1):
        print(f"{i}. {db}")
    choice = input("\nSelect database (number): ").strip()
    if choice.isdigit() and 1 <= int(choice) <= len(databases):
        target_db = databases[int(choice) - 1]
    else:
        raise ValueError("Invalid selection")
elif len(databases) == 1:
    target_db = databases[0]
else:
    raise ValueError("No database specified in .env/sql.env")

print(f"\nTarget: {target_db}")

# Connect
conn = pymssql.connect(
    server=creds.get('DB_SERVER', ''),
    database=target_db,
    user=creds.get('DB_USER', ''),
    password=creds.get('DB_PASSWORD', ''),
    trust_cert=creds.get('DB_TRUST_SERVER_CERTIFICATE', 'False').lower() == 'true'
)

try:
    cursor = conn.cursor()
    
    # Your SQL query here
    sql = """
    SELECT 1
    """
    
    cursor.execute(sql)
    results = cursor.fetchall()
    
    for row in results:
        print(row)
        
finally:
    conn.close()

```

## Workflow

1. Load credentials from `.env/sql.env`
2. Show server/user
3. If multiple databases, ask user to select
4. Connect and execute SQL
5. Always close connection in `finally` block

## Notes
- Password is NEVER printed to chat
- Always confirm target database before executing if ambiguous
- Scripts go in `tools/temp/` only
