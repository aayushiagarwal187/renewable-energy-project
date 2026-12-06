"""Streamlit dashboard for the Renewable Energy Farm Management System."""
import os
import requests
import pandas as pd
import plotly.express as px
import streamlit as st
from dotenv import load_dotenv

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
load_dotenv(os.path.join(ROOT, ".env"))
API_BASE = os.getenv("API_BASE_URL", "http://127.0.0.1:8000").rstrip("/")

st.set_page_config(page_title="Renewable Energy Command Centre", page_icon="🌱", layout="wide")
st.markdown("""<style>
.block-container {padding-top: 1.5rem; padding-bottom: 2rem;}
[data-testid="stMetric"] {background: #f3f7f4; border: 1px solid #dce9df; padding: 14px; border-radius: 12px;}
div[data-testid="stAlert"] {border-radius: 10px;}
</style>""", unsafe_allow_html=True)
st.title("🌱 Renewable Energy Command Centre")
st.caption("Solar • Wind • Hydro • Battery Storage | Live data from TimescaleDB through FastAPI")


def api(path, params=None, method="GET", payload=None):
    try:
        response = requests.request(method, f"{API_BASE}{path}", params=params, json=payload, timeout=8)
        if response.status_code >= 400:
            detail = response.json().get("detail", response.text)
            st.error(f"API error ({response.status_code}): {detail}")
            return None
        return response.json()
    except requests.RequestException:
        st.error(f"Cannot reach FastAPI at {API_BASE}. Start the backend first, then refresh this page.")
        return None


with st.sidebar:
    st.header("Control panel")
    st.write("**API endpoint**")
    st.code(API_BASE)
    if st.button("🔄 Refresh dashboard", use_container_width=True):
        st.cache_data.clear()
        st.rerun()
    st.caption("API documentation: http://127.0.0.1:8000/docs")

facilities = api("/api/facilities")
energy = api("/api/analytics/energy")
readings = api("/api/sensors/readings", {"limit": 1000})
equipment = api("/api/equipment")
anomalies = api("/api/alerts/anomalies")
overdue = api("/api/maintenance", {"overdue_only": "true"})

if facilities is None:
    st.stop()
fac_df = pd.DataFrame(facilities)
energy_df = pd.DataFrame(energy or [])
read_df = pd.DataFrame(readings or [])
equip_df = pd.DataFrame(equipment or [])
anom_df = pd.DataFrame(anomalies or [])
over_df = pd.DataFrame(overdue or [])

active_count = int((fac_df.get("operational_status", pd.Series(dtype=str)) == "Active").sum())
capacity = pd.to_numeric(fac_df.get("installed_capacity_mw", pd.Series(dtype=float)), errors="coerce").fillna(0).sum()
total_generation = pd.to_numeric(energy_df.get("generated_mwh", pd.Series(dtype=float)), errors="coerce").fillna(0).sum()
col1, col2, col3, col4, col5 = st.columns(5)
col1.metric("Facilities", len(fac_df))
col2.metric("Active facilities", active_count)
col3.metric("Installed capacity", f"{capacity:,.1f} MW")
col4.metric("Recorded generation", f"{total_generation:,.1f} MWh")
col5.metric("Open alerts", len(anom_df) + len(over_df))

st.divider()
tab_overview, tab_facilities, tab_sensors, tab_equipment, tab_maintenance, tab_compliance = st.tabs(
    ["📊 Overview", "🏭 Facilities", "📡 Sensor readings", "⚙️ Equipment", "🛠️ Maintenance & alerts", "🌍 Agreements & compliance"])

with tab_overview:
    left, right = st.columns(2)
    with left:
        st.subheader("Generation by facility")
        if not energy_df.empty:
            energy_df["generated_mwh"] = pd.to_numeric(energy_df["generated_mwh"], errors="coerce").fillna(0)
            fig = px.bar(energy_df, x="facility_name", y="generated_mwh", color="facility_type",
                         labels={"facility_name":"Facility", "generated_mwh":"Recorded MWh", "facility_type":"Type"})
            fig.update_layout(xaxis_tickangle=-25, margin=dict(l=10,r=10,t=20,b=10))
            st.plotly_chart(fig, use_container_width=True)
        else:
            st.info("No energy-generation readings yet. Run the sensor simulator after loading sample data.")
    with right:
        st.subheader("Facilities by technology")
        if not fac_df.empty:
            counts = fac_df.groupby("facility_type", as_index=False).size().rename(columns={"size":"facilities"})
            st.plotly_chart(px.pie(counts, names="facility_type", values="facilities", hole=0.45), use_container_width=True)
    st.subheader("Generation trend")
    trend_days = st.slider("Days to show", 1, 30, 7, key="trend_days")
    daily = api("/api/analytics/daily-energy", {"days": trend_days})
    if daily:
        daily_df = pd.DataFrame(daily)
        daily_df["generated_mwh"] = pd.to_numeric(daily_df["generated_mwh"], errors="coerce").fillna(0)
        daily_df["day"] = pd.to_datetime(daily_df["day"])
        trend_fig = px.line(daily_df, x="day", y="generated_mwh", color="facility_name", markers=True,
                            labels={"day": "Date", "generated_mwh": "Generated MWh", "facility_name": "Facility"})
        trend_fig.update_layout(margin=dict(l=10, r=10, t=20, b=10))
        st.plotly_chart(trend_fig, use_container_width=True)
    else:
        st.info("No generation readings in this period. Run the sensor simulator, then refresh.")
    st.subheader("Latest sensor readings")
    if not read_df.empty:
        display_cols = [c for c in ["reading_timestamp", "facility_name", "equipment_name", "sensor_type", "reading_value", "unit_of_measurement", "reading_status"] if c in read_df]
        st.dataframe(read_df[display_cols].head(12), use_container_width=True, hide_index=True)
    else:
        st.info("No sensor readings returned by the API.")

with tab_facilities:
    st.subheader("Facility register")
    st.dataframe(fac_df, use_container_width=True, hide_index=True)
    st.subheader("Add a facility")
    regions = api("/api/regions") or []
    region_options = {f"{r['region_name']} ({r.get('state') or 'State n/a'})": r["region_id"] for r in regions}
    with st.form("add_facility_form", clear_on_submit=True):
        name = st.text_input("Facility name")
        c1, c2 = st.columns(2)
        ftype = c1.selectbox("Technology", ["SOLAR", "WIND", "HYDRO", "BATTERY_STORAGE"])
        status = c2.selectbox("Operational status", ["Active", "Inactive", "Under Maintenance", "Decommissioned"])
        location = st.text_input("Location")
        capacity_mw = st.number_input("Installed capacity (MW)", min_value=0.0, step=1.0)
        commissioning = st.date_input("Commissioning date", value=None)
        region_label = st.selectbox("Region (optional)", ["Not specified"] + list(region_options))
        submitted = st.form_submit_button("Add facility", type="primary")
        if submitted:
            if not name.strip():
                st.warning("Enter a facility name.")
            else:
                body = {"facility_name": name.strip(), "facility_type": ftype, "operational_status": status,
                        "location": location or None, "installed_capacity_mw": capacity_mw,
                        "commissioning_date": commissioning.isoformat() if commissioning else None,
                        "region_id": region_options.get(region_label)}
                created = api("/api/facilities", method="POST", payload=body)
                if created:
                    st.success(f"Added {created['facility_name']} (ID {created['facility_id']}). Refresh to see it in the register.")
                    st.rerun()
    st.subheader("Update facility status/details")
    if not fac_df.empty:
        chosen = st.selectbox("Select facility", fac_df["facility_id"].tolist(), format_func=lambda x: f"{x} · {fac_df.loc[fac_df.facility_id == x, 'facility_name'].iloc[0]}")
        selected = fac_df[fac_df.facility_id == chosen].iloc[0]
        new_status = st.selectbox("New status", ["Active", "Inactive", "Under Maintenance", "Decommissioned"], index=["Active", "Inactive", "Under Maintenance", "Decommissioned"].index(selected["operational_status"]))
        if st.button("Save status", key="update_facility"):
            updated = api(f"/api/facilities/{chosen}", method="PATCH", payload={"operational_status": new_status})
            if updated:
                st.success("Facility updated."); st.rerun()

with tab_sensors:
    st.subheader("Sensor history")
    if not read_df.empty:
        facilities_filter = ["All facilities"] + sorted(read_df["facility_name"].dropna().unique().tolist())
        selected_facility = st.selectbox("Filter facility", facilities_filter)
        filtered = read_df.copy()
        if selected_facility != "All facilities": filtered = filtered[filtered.facility_name == selected_facility]
        if "reading_timestamp" in filtered:
            filtered["reading_timestamp"] = pd.to_datetime(filtered["reading_timestamp"], errors="coerce")
        sensor_types = sorted(filtered["sensor_type"].dropna().unique().tolist()) if "sensor_type" in filtered else []
        chosen_types = st.multiselect("Sensor types", sensor_types, default=sensor_types[:3])
        if chosen_types: filtered = filtered[filtered.sensor_type.isin(chosen_types)]
        if not filtered.empty and "reading_timestamp" in filtered:
            fig = px.line(filtered.sort_values("reading_timestamp"), x="reading_timestamp", y="reading_value", color="sensor_type",
                          markers=True, hover_data=[c for c in ["facility_name", "equipment_name", "unit_of_measurement"] if c in filtered])
            st.plotly_chart(fig, use_container_width=True)
        st.dataframe(filtered, use_container_width=True, hide_index=True)
    else: st.info("Sensor data will appear here after the simulator inserts readings.")

with tab_equipment:
    st.subheader("Equipment and operational status")
    if not equip_df.empty:
        status_filter = st.multiselect("Equipment status", sorted(equip_df.operational_status.dropna().unique()), default=sorted(equip_df.operational_status.dropna().unique()))
        st.dataframe(equip_df[equip_df.operational_status.isin(status_filter)], use_container_width=True, hide_index=True)
        type_counts = equip_df.groupby(["facility_name", "operational_status"], as_index=False).size()
        st.plotly_chart(px.bar(type_counts, x="facility_name", y="size", color="operational_status", barmode="stack",
                               labels={"size":"Equipment count", "facility_name":"Facility"}), use_container_width=True)
    else: st.info("No equipment records found.")

with tab_maintenance:
    a, b = st.columns(2)
    with a:
        st.subheader(f"Overdue maintenance ({len(over_df)})")
        if not over_df.empty: st.dataframe(over_df, use_container_width=True, hide_index=True)
        else: st.success("No overdue maintenance tasks found.")
    with b:
        st.subheader(f"Sensor anomalies ({len(anom_df)})")
        if not anom_df.empty:
            cols = [c for c in ["reading_timestamp", "facility_name", "equipment_name", "sensor_type", "reading_value", "unit_of_measurement", "alert_reason"] if c in anom_df]
            st.dataframe(anom_df[cols], use_container_width=True, hide_index=True)
        else: st.success("No readings breached the configured rule thresholds.")
    st.caption("Anomaly detection uses transparent demonstration thresholds in the FastAPI backend. Adjust them to match the facility's real sensor specifications before operational use.")

with tab_compliance:
    st.subheader("Supply agreements")
    agreements = api("/api/agreements")
    if agreements: st.dataframe(pd.DataFrame(agreements), use_container_width=True, hide_index=True)
    else: st.info("No supply agreements are available yet.")
    st.subheader("Regulatory inspections")
    inspections = api("/api/inspections")
    if inspections: st.dataframe(pd.DataFrame(inspections), use_container_width=True, hide_index=True)
    else: st.info("No regulatory inspection records are available yet.")
    st.subheader("Carbon credits")
    credits = api("/api/carbon-credits")
    if credits:
        credit_df = pd.DataFrame(credits)
        st.dataframe(credit_df, use_container_width=True, hide_index=True)
        if "estimated_emissions_avoided_tonnes" in credit_df:
            avoided = pd.to_numeric(credit_df["estimated_emissions_avoided_tonnes"], errors="coerce").fillna(0).sum()
            st.metric("Estimated emissions avoided", f"{avoided:,.2f} tonnes")
    else: st.info("No carbon-credit records are available yet.")

st.divider()
st.caption("Academic prototype • Data served by FastAPI • TimescaleDB/PostgreSQL time-series storage")
