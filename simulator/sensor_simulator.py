"""
Renewable Energy Farm Management System — IoT Sensor Simulator
================================================================
Generates plausible sensor readings and inserts them into the
sensor_readings table using psycopg2 with parameterized queries.

Usage:
    python simulator/sensor_simulator.py

Configuration:
    Reads DATABASE_URL from the project .env file.
    Does not print credentials or connection strings.

Behavior:
    1. Connects to the database using DATABASE_URL from .env.
    2. Fetches all active sensors and their types.
    3. Generates realistic readings based on sensor type.
    4. Inserts readings using parameterized INSERT statements.
    5. Runs for a configurable number of cycles with a delay.
    6. Handles database errors and closes resources safely.
"""

import os          # Access environment variables and file paths
import sys         # System exit on critical errors
import time        # Sleep between simulation cycles
import random      # Generate plausible random sensor values
import logging     # Structured logging instead of bare print statements
from datetime import datetime, timezone  # Timestamps for readings
from pathlib import Path  # Resolve project root for .env

import psycopg2    # PostgreSQL/TimescaleDB database driver

# ---------------------------------------------------------------------------
# Attempt to import dotenv; provide a helpful message if missing
# ---------------------------------------------------------------------------
try:
    from dotenv import load_dotenv
except ImportError:
    print("ERROR: python-dotenv is required. Install with:")
    print("  pip install python-dotenv")
    sys.exit(1)

# ---------------------------------------------------------------------------
# Logging configuration
# ---------------------------------------------------------------------------
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s  %(levelname)-8s  %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
logger = logging.getLogger("sensor_simulator")

# ---------------------------------------------------------------------------
# Constants — simulation parameters
# ---------------------------------------------------------------------------
# Number of simulation cycles (set to 0 for infinite loop)
SIMULATION_CYCLES = 5

# Seconds to wait between each cycle
CYCLE_DELAY_SECONDS = 3

# ---------------------------------------------------------------------------
# Sensor value generators
# ---------------------------------------------------------------------------
# Each function returns (reading_value, unit_of_measurement) for the
# given sensor type. Values are chosen to be physically plausible for
# renewable energy equipment in India.

def generate_solar_irradiance():
    """Solar irradiance: 0–1200 W/m² depending on time of day."""
    hour = datetime.now().hour
    # Higher irradiance during midday (9–16), lower at edges
    if 6 <= hour <= 18:
        base = 400 + (600 * max(0, 1 - abs(hour - 12) / 6))
        value = round(base + random.uniform(-50, 50), 2)
    else:
        value = round(random.uniform(0, 10), 2)  # Night: near zero
    return (value, "W/m2")

def generate_wind_speed():
    """Wind speed: 0–30 m/s, typically 5–20 m/s in wind farm regions."""
    value = round(random.uniform(3.0, 25.0), 2)
    return (value, "m/s")

def generate_water_flow():
    """Water flow rate: 100–600 m³/s for hydroelectric stations."""
    value = round(random.uniform(100.0, 600.0), 2)
    return (value, "m3/s")

def generate_temperature():
    """Temperature: 15–50°C for equipment in Indian climate."""
    value = round(random.uniform(20.0, 48.0), 1)
    return (value, "C")

def generate_energy_generation():
    """Energy generation: 0.1–300 MWh depending on equipment capacity."""
    value = round(random.uniform(0.5, 250.0), 2)
    return (value, "MWh")

def generate_battery_charge():
    """Battery state of charge: 10–100%."""
    value = round(random.uniform(10.0, 100.0), 2)
    return (value, "%")

def generate_battery_health():
    """Battery state of health: 70–100%."""
    value = round(random.uniform(75.0, 100.0), 2)
    return (value, "%")

def generate_voltage():
    """Voltage: 220–440 V for typical grid-tied equipment."""
    value = round(random.uniform(220.0, 440.0), 2)
    return (value, "V")

def generate_current():
    """Current: 10–500 A for generation equipment."""
    value = round(random.uniform(10.0, 500.0), 2)
    return (value, "A")

def generate_equipment_vibration():
    """Vibration level: 0.1–10 mm/s RMS for rotating equipment."""
    value = round(random.uniform(0.1, 8.0), 3)
    return (value, "mm/s")

# ---------------------------------------------------------------------------
# Mapping from sensor_type to generator function
# ---------------------------------------------------------------------------
SENSOR_GENERATORS = {
    "SOLAR_IRRADIANCE":   generate_solar_irradiance,
    "WIND_SPEED":         generate_wind_speed,
    "WATER_FLOW":         generate_water_flow,
    "TEMPERATURE":        generate_temperature,
    "ENERGY_GENERATION":  generate_energy_generation,
    "BATTERY_CHARGE":     generate_battery_charge,
    "BATTERY_HEALTH":     generate_battery_health,
    "VOLTAGE":            generate_voltage,
    "CURRENT":            generate_current,
    "EQUIPMENT_VIBRATION":generate_equipment_vibration,
}

# ---------------------------------------------------------------------------
# Database operations
# ---------------------------------------------------------------------------

def get_database_url():
    """
    Load DATABASE_URL from the project .env file.
    Resolves the .env path relative to the project root directory.
    """
    # Determine project root: parent of the simulator/ directory
    project_root = Path(__file__).resolve().parent.parent
    env_path = project_root / ".env"

    if not env_path.exists():
        logger.error(".env file not found at %s", env_path)
        sys.exit(1)

    # Load environment variables from the .env file
    load_dotenv(env_path)

    db_url = os.getenv("DATABASE_URL")
    if not db_url:
        logger.error("DATABASE_URL is not set in .env")
        sys.exit(1)

    # Confirm loading without printing the URL itself
    logger.info("DATABASE_URL loaded from %s", env_path)
    return db_url


def fetch_active_sensors(cursor):
    """
    Fetch all active sensors from the database.
    Returns a list of (sensor_id, sensor_type) tuples.
    """
    cursor.execute(
        "SELECT sensor_id, sensor_type FROM sensors WHERE status = 'Active' ORDER BY sensor_id"
    )
    sensors = cursor.fetchall()
    logger.info("Found %d active sensors", len(sensors))
    return sensors


def insert_reading(cursor, sensor_id, reading_value, unit_of_measurement, reading_timestamp):
    """
    Insert a single sensor reading using a parameterized query.
    Prevents SQL injection and ensures type safety.
    """
    cursor.execute(
        """
        INSERT INTO sensor_readings (sensor_id, reading_value, unit_of_measurement, reading_status, reading_timestamp)
        VALUES (%s, %s, %s, %s, %s)
        """,
        (sensor_id, reading_value, unit_of_measurement, "Valid", reading_timestamp),
    )


# ---------------------------------------------------------------------------
# Main simulation loop
# ---------------------------------------------------------------------------

def run_simulation():
    """
    Main entry point for the sensor simulator.
    Connects to the database, fetches sensors, and generates readings.
    """
    db_url = get_database_url()

    # Establish database connection
    conn = None
    try:
        conn = psycopg2.connect(db_url, connect_timeout=10)
        conn.autocommit = False  # Use explicit transactions
        logger.info("Database connection established")
    except psycopg2.OperationalError as e:
        logger.error("Failed to connect to database: %s", str(e)[:200])
        sys.exit(1)

    cursor = None
    try:
        cursor = conn.cursor()

        # Fetch all active sensors
        active_sensors = fetch_active_sensors(cursor)

        if not active_sensors:
            logger.warning("No active sensors found. Insert sensor records first.")
            return

        # Determine cycle count
        cycles = SIMULATION_CYCLES if SIMULATION_CYCLES > 0 else float("inf")
        cycle_num = 0

        while cycle_num < cycles:
            cycle_num += 1
            logger.info("=== Simulation Cycle %d ===", cycle_num)

            # Current timestamp for this batch of readings
            now = datetime.now(timezone.utc)

            readings_inserted = 0

            for sensor_id, sensor_type in active_sensors:
                # Look up the generator for this sensor type
                generator = SENSOR_GENERATORS.get(sensor_type)

                if generator is None:
                    logger.warning(
                        "No generator for sensor_type '%s' (sensor_id=%d). Skipping.",
                        sensor_type, sensor_id,
                    )
                    continue

                # Generate a plausible reading
                reading_value, unit = generator()

                # Insert the reading
                try:
                    insert_reading(cursor, sensor_id, reading_value, unit, now)
                    readings_inserted += 1
                except psycopg2.Error as e:
                    logger.error(
                        "Failed to insert reading for sensor %d: %s",
                        sensor_id, str(e)[:200],
                    )
                    conn.rollback()  # Roll back the failed transaction
                    continue

            # Commit the batch of readings for this cycle
            conn.commit()
            logger.info(
                "Cycle %d complete: %d readings inserted at %s",
                cycle_num, readings_inserted, now.isoformat(),
            )

            # Wait before next cycle (skip delay on last cycle)
            if cycle_num < cycles:
                logger.info("Waiting %d seconds before next cycle...", CYCLE_DELAY_SECONDS)
                time.sleep(CYCLE_DELAY_SECONDS)

    except KeyboardInterrupt:
        # Graceful shutdown on Ctrl+C
        logger.info("Simulation interrupted by user (Ctrl+C)")
    except psycopg2.Error as e:
        logger.error("Database error: %s", str(e)[:200])
    finally:
        # Close database resources safely
        if cursor is not None:
            cursor.close()
            logger.info("Database cursor closed")
        if conn is not None:
            conn.close()
            logger.info("Database connection closed")

    logger.info("Sensor simulator finished")


# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------
if __name__ == "__main__":
    run_simulation()
