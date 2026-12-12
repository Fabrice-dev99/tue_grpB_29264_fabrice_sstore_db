# ============================================================================
# Student Name : NTWAZANGABO Fabrice
# Student ID   : 29264
# Group        : Tue (Group B)
# Project Name : Superstore Retail Sales Analytics (sstore)
# File         : innovation/app.py
# Purpose      : Task 2 Innovation - Live Streamlit Analytics & PL/SQL App
# ============================================================================

import streamlit as st
import oracledb
import pandas as pd

st.set_page_config(
    page_title="Superstore (sstore) Live Oracle Analytics",
    page_icon="📊",
    layout="wide"
)

st.title("📊 Superstore Retail Sales Analytics (`sstore`) — Live Oracle PDB Dashboard")
st.caption("Student: NTWAZANGABO Fabrice (29264) | Group: Tue (Group B) | PDB: tue_29264_fabrice_sstore_db")

# ----------------------------------------------------------------------------
# Sidebar: Secure Runtime Connection (No Hardcoded Passwords)
# ----------------------------------------------------------------------------
st.sidebar.header("🔌 Oracle PDB Connection")
db_host = st.sidebar.text_input("Host", value="localhost")
db_port = st.sidebar.number_input("Port", value=1521, step=1)
db_service = st.sidebar.text_input("Service Name (PDB)", value="tue_29264_fabrice_sstore_db")
db_user = st.sidebar.text_input("Username", value="fabrice_admin")
db_password = st.sidebar.text_input("Password", type="password", placeholder="Enter your PDB password")

if not db_password:
    st.info("👈 Enter your Oracle PDB password in the sidebar to connect live to **tue_29264_fabrice_sstore_db**.")
    st.stop()

dsn = f"{db_host}:{int(db_port)}/{db_service}"

def get_connection():
    return oracledb.connect(user=db_user, password=db_password, dsn=dsn)

try:
    conn = get_connection()
except Exception as e:
    st.error(f"Connection failed: {e}")
    st.stop()

# ----------------------------------------------------------------------------
# Tabs: 1. Executive KPIs & Charts | 2. Live PL/SQL & Trigger Demo | 3. Security Audit Log
# ----------------------------------------------------------------------------
tab1, tab2, tab3 = st.tabs([
    "📈 Executive Sales & Profit Analytics",
    "⚙️ Live PL/SQL & Trigger Enforcement",
    "🛡️ Security & Audit Log Monitor"
])

# ============================================================================
# TAB 1: Live KPIs & Interactive Filters
# ============================================================================
with tab1:
    regions_df = pd.read_sql("SELECT DISTINCT region FROM location ORDER BY region", conn)
    selected_regions = st.multiselect(
        "Filter by Region:",
        options=regions_df["REGION"].tolist(),
        default=regions_df["REGION"].tolist()
    )

    if selected_regions:
        placeholders = ",".join([f":r{i}" for i in range(len(selected_regions))])
        bind_params = {f"r{i}": r for i, r in enumerate(selected_regions)}

        kpi_sql = f"""
            SELECT
                COUNT(DISTINCT oh.order_id) AS total_orders,
                ROUND(NVL(SUM(oi.sales), 0), 2) AS total_sales,
                ROUND(NVL(SUM(oi.profit), 0), 2) AS total_profit,
                ROUND(NVL(SUM(oi.profit) / NULLIF(SUM(oi.sales), 0) * 100, 0), 2) AS profit_margin_pct
            FROM order_header oh
            JOIN location l ON oh.postal_code = l.postal_code
            JOIN order_item oi ON oh.order_id = oi.order_id
            WHERE l.region IN ({placeholders})
        """
        kpi_df = pd.read_sql(kpi_sql, conn, params=bind_params)

        c1, c2, c3, c4 = st.columns(4)
        c1.metric("Total Orders", f"{int(kpi_df['TOTAL_ORDERS'][0]):,}")
        c2.metric("Total Sales (USD)", f"${kpi_df['TOTAL_SALES'][0]:,.2f}")
        c3.metric("Total Profit (USD)", f"${kpi_df['TOTAL_PROFIT'][0]:,.2f}")
        c4.metric("Net Profit Margin", f"{kpi_df['PROFIT_MARGIN_PCT'][0]}%")

        col_left, col_right = st.columns(2)

        with col_left:
            st.subheader("Sales & Profit by Category")
            cat_sql = f"""
                SELECT c.category_name,
                       ROUND(SUM(oi.sales), 2) AS sales,
                       ROUND(SUM(oi.profit), 2) AS profit
                FROM order_item oi
                JOIN product p ON oi.product_id = p.product_id
                JOIN category c ON p.sub_category_id = c.sub_category_id
                JOIN order_header oh ON oi.order_id = oh.order_id
                JOIN location l ON oh.postal_code = l.postal_code
                WHERE l.region IN ({placeholders})
                GROUP BY c.category_name
                ORDER BY sales DESC
            """
            cat_df = pd.read_sql(cat_sql, conn, params=bind_params)
            st.bar_chart(cat_df.set_index("CATEGORY_NAME")[["SALES", "PROFIT"]])

        with col_right:
            st.subheader("Top Products by Profit (Window Ranking)")
            rank_sql = f"""
                SELECT * FROM (
                    SELECT c.category_name,
                           p.product_name,
                           ROUND(SUM(oi.profit), 2) AS total_profit,
                           RANK() OVER (PARTITION BY c.category_name ORDER BY SUM(oi.profit) DESC) AS cat_rank
                    FROM order_item oi
                    JOIN product p ON oi.product_id = p.product_id
                    JOIN category c ON p.sub_category_id = c.sub_category_id
                    JOIN order_header oh ON oi.order_id = oh.order_id
                    JOIN location l ON oh.postal_code = l.postal_code
                    WHERE l.region IN ({placeholders})
                    GROUP BY c.category_name, p.product_name
                )
                WHERE cat_rank <= 3
                ORDER BY category_name, cat_rank
            """
            rank_df = pd.read_sql(rank_sql, conn, params=bind_params)
            st.dataframe(rank_df, use_container_width=True)

# ============================================================================
# TAB 2: Live PL/SQL Function & Trigger Enforcement Demo
# ============================================================================
with tab2:
    st.subheader("1. Call PL/SQL Functions Live (`fn_get_customer_tier`)")
    cust_list = pd.read_sql("SELECT customer_id, customer_name, segment FROM customer FETCH FIRST 25 ROWS ONLY", conn)
    selected_cust = st.selectbox("Select a Customer:", cust_list["CUSTOMER_ID"].tolist())

    if st.button("Check Loyalty Tier via PL/SQL"):
        cur = conn.cursor()
        tier = cur.callfunc("pkg_sstore_orders.fn_get_customer_tier", str, [selected_cust])
        st.success(f"Customer **{selected_cust}** Loyalty Tier = **{tier}**")

    st.divider()
    st.subheader("2. Live Trigger Security Test (Business Rules Enforced in PL/SQL)")
    st.write("Attempting to insert a new customer record directly through the app. On weekdays (Mon–Fri) or public holidays, the Phase VI database trigger blocks it and records a `DENIED` row in `AUDIT_LOG`.")

    test_id = st.text_input("Test Customer ID", value="APP-TEST-01")
    test_name = st.text_input("Test Customer Name", value="Streamlit Live Demo User")
    test_seg = st.selectbox("Segment", ["Consumer", "Corporate", "Home Office"])

    if st.button("Attempt INSERT into CUSTOMER"):
        cur = conn.cursor()
        try:
            cur.execute(
                "INSERT INTO customer (customer_id, customer_name, segment) VALUES (:1, :2, :3)",
                [test_id, test_name, test_seg]
            )
            conn.commit()
            st.success(f"ALLOWED (Weekend/Non-Holiday): Inserted {test_id}!")
        except oracledb.DatabaseError as err:
            conn.rollback()
            st.error(f"BLOCKED BY DATABASE TRIGGER: {err}")

# ============================================================================
# TAB 3: Real-Time Audit Log Monitoring
# ============================================================================
with tab3:
    st.subheader("🛡️ Live `AUDIT_LOG` Table (Autonomous Transaction Records)")
    if st.button("Refresh Audit Log"):
        st.rerun()

    audit_df = pd.read_sql("""
        SELECT audit_id,
               db_user,
               TO_CHAR(attempt_time, 'YYYY-MM-DD HH24:MI:SS') AS attempt_time,
               table_name,
               operation_type,
               result_status,
               reason_msg
        FROM audit_log
        ORDER BY audit_id DESC
        FETCH FIRST 20 ROWS ONLY
    """, conn)
    st.dataframe(audit_df, use_container_width=True)

conn.close()
