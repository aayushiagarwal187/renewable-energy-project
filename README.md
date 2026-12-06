# Renewable Energy Farm Management System

A college-project implementation for managing solar, wind, hydroelectric and battery-storage facilities using **TimescaleDB (PostgreSQL)**, **FastAPI**, and **Streamlit + Plotly**.

## What is implemented here

### Member 2: Backend, analytics and API
- FastAPI application with interactive API documentation.
- Facility list/create/update endpoints with input validation.
- Equipment, sensors, sensor-history and maintenance endpoints.
- Overdue maintenance identification.
- Rule-based anomaly detection for temperature, wind speed, irradiance, battery charge/health, vibration, voltage and invalid/suspect readings.
- Per-facility and daily energy-generation statistics.
- Supply agreement, regulatory inspection and carbon-credit read endpoints.
- Parameterized SQL queries and database error handling.

### Member 3: Frontend, dashboard and documentation
- Streamlit dashboard with overview metrics.
- Plotly generation, technology mix, equipment status and sensor-history charts.
- Facility listing, add-facility form and facility-status update form.
- Sensor history, equipment status, overdue maintenance and anomaly tables.
- Supply agreements, inspections and carbon-credit sections.
- Project run instructions and demo sequence below.

The existing `database/` schema, sample data, verification SQL, documentation and `simulator/sensor_simulator.py` from the uploaded project are retained.

## 1. Requirements

- Python 3.10 or newer
- A running TimescaleDB/PostgreSQL instance with the TimescaleDB extension enabled
- The existing database schema and sample data scripts

## 2. Configure the database

1. In the project root, copy `.env.example` to `.env`.
2. Set `DATABASE_URL` to the connection URL for your TimescaleDB instance. Do not commit or share `.env` because it can contain a password.
3. Install dependencies:

   ```bash
   python -m venv .venv
   ```

   Windows PowerShell:

   ```powershell
   .\.venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   ```

   macOS/Linux:

   ```bash
   source .venv/bin/activate
   pip install -r requirements.txt
   ```

4. Execute `database/schema.sql` against the target database, followed by `database/sample_data.sql`. Use your database provider's SQL editor or `psql`/pgAdmin. Run sample data only once unless you have cleared the existing sample rows, because its explicit IDs are intended for a clean demo database.
5. Run `database/verification_queries.sql` to verify the schema and sample data.

## 3. Start the FastAPI backend

From the project root, with the virtual environment active:

```bash
uvicorn backend.main:app --reload --host 127.0.0.1 --port 8000
```

Check `http://127.0.0.1:8000/health`. A successful response includes `"status": "ok"` and database information. Open `http://127.0.0.1:8000/docs` to test endpoints interactively.

## 4. Start the Streamlit dashboard

Open a **second terminal** in the project root, activate the same virtual environment, and run:

```bash
streamlit run frontend/app.py
```

Streamlit prints the local dashboard URL, usually `http://localhost:8501`.

If the backend is hosted somewhere other than `127.0.0.1:8000`, change `API_BASE_URL` in `.env` and restart Streamlit.

## 5. Run the sensor simulator

Open a **third terminal** in the project root, activate the environment, and run:

```bash
python simulator/sensor_simulator.py
```

The supplied simulator inserts a few cycles of readings for active sensors. Refresh the dashboard to see the new rows and updated charts. Confirm inserts using `/api/sensors/readings` or the database verification queries.

## Main API routes

| Method | Route | Purpose |
|---|---|---|
| GET | `/health` | Verify API and database connection |
| GET | `/api/regions` | Region list |
| GET | `/api/facilities` | List facilities; optional `facility_type` and `status` filters |
| POST | `/api/facilities` | Add a facility |
| PATCH | `/api/facilities/{facility_id}` | Update facility fields |
| GET | `/api/equipment` | Equipment; optional `facility_id` filter |
| GET | `/api/sensors` | Sensor metadata |
| GET | `/api/sensors/readings` | Time-series readings; optional `sensor_id`, `facility_id`, `limit` |
| GET | `/api/maintenance?overdue_only=true` | Maintenance records or overdue tasks only |
| POST | `/api/maintenance` | Create a maintenance record |
| GET | `/api/analytics/energy` | Recorded generation grouped by facility |
| GET | `/api/analytics/daily-energy?days=7` | Daily generation time series |
| GET | `/api/alerts/anomalies` | Readings flagged by rule-based checks |
| GET | `/api/agreements` | Supply agreements |
| GET | `/api/inspections` | Regulatory inspections |
| GET | `/api/carbon-credits` | Carbon credit records |

## Suggested demonstration flow

1. Show the TimescaleDB schema and explain that `sensor_readings` is the time-series table and uses the sensor/time relationship.
2. Open `/health` and `/docs` to prove the API is connected to the database.
3. Show the facility list and energy analytics in the dashboard.
4. Add a demo facility through the form and show the new record in the dashboard/database.
5. Run the sensor simulator, refresh the dashboard, and show recent readings and Plotly charts.
6. Show the anomaly and overdue maintenance panels. Explain that the anomaly thresholds are demonstration rules, not a trained ML model.
7. Show supply agreements, regulatory inspections and carbon credits.

## Notes / limitations

- Configure the database URL yourself; credentials are deliberately not included in the project.
- The anomaly detector is rule-based and designed to be explainable in a classroom demonstration.
- The generation chart sums the readings labelled `ENERGY_GENERATION` in the selected database range. If readings are cumulative meter totals rather than interval energy, use deltas instead of a simple sum.
- This is a prototype, not a production deployment. Before public deployment, restrict CORS, add authentication/authorization, use secrets management, and review anomaly thresholds and database permissions.
