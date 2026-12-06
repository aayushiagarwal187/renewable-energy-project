import os  # Access environment variables
import psycopg2  # Connect to PostgreSQL/TimescaleDB
from dotenv import load_dotenv  # Load environment settings

load_dotenv()  # Read the .env file

DATABASE_URL = os.getenv("DATABASE_URL")  # Get the connection string

if not DATABASE_URL:  # Check whether the setting exists
    print("ERROR: DATABASE_URL is missing from .env")
else:
    try:
        # Attempt to connect to the database
        conn = psycopg2.connect(DATABASE_URL, connect_timeout=10)

        # Create a cursor to run SQL commands
        cursor = conn.cursor()

        # Check the database connection
        cursor.execute("SELECT current_database(), NOW()")

        # Read the result
        result = cursor.fetchone()

        # Display non-sensitive information
        print("DATABASE CONNECTION SUCCESSFUL!")
        print("Database:", result[0])
        print("Server time:", result[1])

        # Close the cursor and connection
        cursor.close()
        conn.close()

    except psycopg2.OperationalError as error:
        # Display the error without printing the connection string
        message = str(error)

        # Remove common credential-related details from the message
        for secret in [
            DATABASE_URL,
            os.getenv("PGPASSWORD", ""),
        ]:
            if secret:
                message = message.replace(secret, "[REDACTED]")

        print("DATABASE CONNECTION FAILED")
        print("Details:", message[:1000])