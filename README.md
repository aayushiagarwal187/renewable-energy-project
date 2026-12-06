# Renewable Energy Farm Management System

A centralized monitoring and management platform for renewable energy infrastructure, designed to oversee **solar, wind, hydroelectric and battery-storage facilities** through real-time sensor data, energy analytics and operational monitoring.

Built using **FastAPI, PostgreSQL (TimescaleDB), Streamlit and Plotly**, the system integrates time-series data management, facility administration, equipment monitoring and rule-based anomaly detection into a unified dashboard.

## Overview

Managing multiple renewable energy facilities requires continuous monitoring of energy generation, equipment performance, sensor readings and maintenance activities.

This project addresses these requirements through a centralized platform that enables users to monitor facility operations, analyze energy-generation trends, identify abnormal sensor readings and track maintenance requirements.

## Key Features

### Facility Management
- View and manage renewable energy facilities across different technologies.
- Add new facilities and update existing facility information.
- Monitor facility status and associated equipment.

### Energy Analytics
- Track energy generation across individual facilities.
- Analyze daily energy-generation trends.
- Visualize the distribution of different renewable energy technologies.
- Explore generation statistics through interactive Plotly charts.

### Sensor Monitoring & Anomaly Detection
- Store and retrieve time-series sensor readings using TimescaleDB.
- Monitor parameters such as temperature, wind speed, irradiance, voltage, vibration and battery health.
- Identify abnormal or potentially invalid readings using rule-based anomaly detection.
- Visualize historical sensor data.

### Equipment & Maintenance
- Monitor equipment status across facilities.
- Maintain equipment maintenance records.
- Identify overdue maintenance activities.

### Operational & Regulatory Monitoring
- View energy supply agreements.
- Track regulatory inspection records.
- Monitor carbon-credit records.

## Technology Stack

| Component | Technologies |
|---|---|
| Backend | Python, FastAPI |
| Database | PostgreSQL, TimescaleDB |
| Frontend | Streamlit |
| Data Visualization | Plotly |
| Database Connectivity | psycopg2 |
| Data Simulation | Python |

## System Architecture

The application follows a modular architecture consisting of three primary components:

1. **Frontend:** Streamlit provides an interactive dashboard for facility management, sensor monitoring and data visualization.
2. **Backend:** FastAPI exposes RESTful endpoints for facility operations, sensor data retrieval, maintenance tracking and analytics.
3. **Database:** PostgreSQL with TimescaleDB stores relational project data and time-series sensor readings.

A sensor simulator generates sample readings to demonstrate the data ingestion and monitoring workflow.

```text
          Sensor Simulator
                 |
                 v
        TimescaleDB Database
                 |
                 v
          FastAPI Backend
                 |
                 v
        Streamlit Dashboard
                 |
                 v
       Interactive Visualizations
```

## Project Structure

```text
Renewable-Energy-Farm-Management/
│
├── backend/
│   └── main.py
│
├── frontend/
│   └── app.py
│
├── database/
│   ├── schema.sql
│   ├── sample_data.sql
│   └── verification_queries.sql
│
├── simulator/
│   └── sensor_simulator.py
│
├── requirements.txt
├── .env.example
└── README.md
```

## Getting Started

### Prerequisites

- Python 3.10+
- PostgreSQL with TimescaleDB extension enabled
- Git

### 1. Clone the Repository

```bash
git clone <repository-url>
cd Renewable-Energy-Farm-Management
```

### 2. Set Up the Environment

```bash
python -m venv .venv
```

Activate the environment:

**Windows:**
```powershell
.venv\Scripts\Activate.ps1
```

**macOS/Linux:**
```bash
source .venv/bin/activate
```

Install dependencies:

```bash
pip install -r requirements.txt
```

### 3. Configure the Database

- Create a PostgreSQL database with TimescaleDB enabled.
- Configure the database connection in your `.env` file using `.env.example` as a reference.
- Execute `database/schema.sql`.
- Execute `database/sample_data.sql` to populate demonstration data.
- Run `database/verification_queries.sql` to verify the setup.

### 4. Start the Backend

```bash
uvicorn backend.main:app --reload
```

API documentation:

`http://127.0.0.1:8000/docs`

### 5. Launch the Dashboard

In a separate terminal:

```bash
streamlit run frontend/app.py
```

### 6. Generate Sensor Data

In another terminal:

```bash
python simulator/sensor_simulator.py
```

Refresh the dashboard to explore newly generated sensor readings and updated analytics.

## API Overview

The FastAPI backend exposes REST endpoints for:

- Facility and regional information
- Equipment and sensor management
- Historical sensor readings
- Maintenance records and overdue task identification
- Energy-generation analytics
- Anomaly detection
- Supply agreements and regulatory inspections
- Carbon-credit records

Interactive endpoint documentation is available through FastAPI's Swagger UI at `/docs`.

## Current Scope & Future Enhancements

The current implementation focuses on centralized monitoring, operational visibility and rule-based anomaly detection.

Potential extensions include:

- Machine learning-based anomaly detection using historical sensor data.
- Energy-generation forecasting using time-series models.
- Predictive maintenance based on equipment performance.
- Automated alerts for abnormal operating conditions.
- Role-based access control and facility-level user permissions.

## Important Note

This project is an academic prototype using simulated sensor readings and demonstration anomaly-detection thresholds. The anomaly detection component is rule-based and does not currently use a trained machine learning model.

---

**Developed as an academic project exploring renewable energy infrastructure management, time-series databases, backend development and interactive data analytics.**
