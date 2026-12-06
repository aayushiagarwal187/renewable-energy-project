"""
Renewable Energy Farm Management System — SQL Execution Helper
================================================================
Safely executes a SQL file against the configured database.
Reads DATABASE_URL from the project .env file.

Usage:
    python database/run_sql.py database/schema.sql
    python database/run_sql.py database/sample_data.sql
    python database/run_sql.py database/verification_queries.sql

Safety:
    - Does NOT print DATABASE_URL or credentials.
    - Displays each query result for verification scripts.
"""

import os
import sys
from pathlib import Path

import psycopg2
import psycopg2.extensions
from dotenv import load_dotenv


def main():
    # ----------------------------------------------------------------
    # 1. Validate arguments
    # ----------------------------------------------------------------
    if len(sys.argv) < 2:
        print("Usage: python database/run_sql.py <path_to_sql_file>")
        print("Example: python database/run_sql.py database/schema.sql")
        sys.exit(1)

    sql_file = Path(sys.argv[1])
    if not sql_file.exists():
        print(f"ERROR: SQL file not found: {sql_file}")
        sys.exit(1)

    # ----------------------------------------------------------------
    # 2. Load DATABASE_URL from .env
    # ----------------------------------------------------------------
    project_root = Path(__file__).resolve().parent.parent
    env_path = project_root / ".env"

    if not env_path.exists():
        env_path = Path(".env")

    load_dotenv(env_path)
    db_url = os.getenv("DATABASE_URL")

    if not db_url:
        print("ERROR: DATABASE_URL is not set in .env")
        sys.exit(1)

    print(f"DATABASE_URL: loaded from {env_path}")
    print(f"SQL file: {sql_file}")
    print("-" * 60)

    # ----------------------------------------------------------------
    # 3. Read the SQL file and split into individual statements
    # ----------------------------------------------------------------
    with open(sql_file, "r", encoding="utf-8") as f:
        sql_content = f.read()

    if not sql_content.strip():
        print("ERROR: SQL file is empty")
        sys.exit(1)

    # ----------------------------------------------------------------
    # 4. Execute the SQL
    # ----------------------------------------------------------------
    conn = None
    cursor = None
    try:
        conn = psycopg2.connect(db_url, connect_timeout=15)
        # Use autocommit so BEGIN/COMMIT in the SQL file are honored
        conn.autocommit = True
        cursor = conn.cursor()

        print("Connected to database. Executing SQL...")
        print("=" * 60)

        # Split on semicolons to execute statements individually
        # This allows us to capture SELECT results
        # We use psycopg2's built-in execution for the whole file
        # but handle results statement by statement
        statements = []
        current = []
        in_dollar_quote = False

        for line in sql_content.split('\n'):
            stripped = line.strip()
            # Skip empty lines and comments at statement boundaries
            if not stripped or stripped.startswith('--'):
                if current:
                    current.append(line)
                continue
            current.append(line)

            # Track dollar-quoting for functions
            if '$$' in line:
                in_dollar_quote = not in_dollar_quote

            if stripped.endswith(';') and not in_dollar_quote:
                stmt = '\n'.join(current).strip()
                if stmt and stmt != ';':
                    statements.append(stmt)
                current = []

        # Handle any remaining content
        if current:
            stmt = '\n'.join(current).strip()
            if stmt:
                statements.append(stmt)

        result_count = 0
        for i, stmt in enumerate(statements):
            # Skip empty or comment-only statements
            clean = stmt.strip()
            if not clean or all(l.strip().startswith('--') or not l.strip() for l in clean.split('\n')):
                continue

            try:
                cursor.execute(stmt)

                # Check if this statement returns results
                if cursor.description:
                    result_count += 1
                    col_names = [desc[0] for desc in cursor.description]
                    print(f"\n--- Result Set {result_count} ---")
                    print(" | ".join(col_names))
                    print("-" * min(80, len(" | ".join(col_names)) + 5))

                    rows = cursor.fetchall()
                    for row in rows:
                        print(" | ".join(str(v) if v is not None else "NULL" for v in row))
                    print(f"({len(rows)} rows)")
                else:
                    # For non-SELECT statements, show a brief confirmation
                    status = cursor.statusmessage
                    if status and not status.startswith('SET'):
                        # Show meaningful status messages
                        first_word = clean.split()[0].upper() if clean.split() else ""
                        if first_word in ('CREATE', 'INSERT', 'SELECT', 'BEGIN', 'COMMIT', 'ALTER'):
                            print(f"  [{status}]")

            except psycopg2.Error as e:
                error_msg = str(e).strip()
                # Don't fail on "already exists" notices
                if 'already exists' in error_msg:
                    print(f"  [NOTICE: {error_msg.split(chr(10))[0]}]")
                else:
                    print(f"\n  ERROR in statement {i+1}:")
                    # Show first 2 lines of the statement for context
                    stmt_preview = '\n'.join(clean.split('\n')[:2])
                    print(f"  SQL: {stmt_preview[:200]}")
                    print(f"  Error: {error_msg[:300]}")
                    # Reset connection state after error
                    if conn.info.transaction_status != psycopg2.extensions.TRANSACTION_STATUS_IDLE:
                        conn.rollback()

        print("\n" + "=" * 60)
        print(f"SQL execution completed. {result_count} result set(s) returned.")

    except psycopg2.Error as e:
        error_msg = str(e)
        if db_url and db_url in error_msg:
            error_msg = error_msg.replace(db_url, "[REDACTED]")
        print(f"\nCONNECTION ERROR:\n{error_msg}")
        sys.exit(1)
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()
        print("Database connection closed.")


if __name__ == "__main__":
    main()
