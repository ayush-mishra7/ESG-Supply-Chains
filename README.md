# ESG & Supply Chain Risk Command Center

A case-study style, end-to-end data analytics project that combines **supply chain operations** and **ESG (Environmental, Social, Governance)** insights using **MySQL**, **Python**, and **Tableau Public**.

The goal of this project is to simulate how a large enterprise could monitor **supplier risk**, **delivery reliability**, and **ESG performance** from a single command-center dashboard.

---

## 📸 Dashboard Overview

![ESG & Supply Chain Risk Command Center](esg_supply_chain_dashboard.png)

> _Screenshot exported from Tableau Public.  
> Place the image in the project root as `esg_supply_chain_dashboard.png` or update the path accordingly._

---

## 📚 Business Context

Modern supply chains are under pressure from:

- **Delivery risk** – late shipments, unstable lead times, missed quantities  
- **ESG & sustainability pressure** – investors, regulators, and customers demand visibility into ethical & environmental performance  
- **Concentration risk** – overdependence on high-risk regions or suppliers  

Most organizations track these dimensions **in silos** (operations vs ESG). This project demonstrates how to **merge them into a unified analytics layer** that helps leaders answer questions like:

- Which suppliers are both **operationally risky** *and* **ESG risky**?  
- Where do we have **high spend with mid-to-high risk** that requires mitigation plans?  
- How do **regional geo-political risks** and **ESG scores** correlate with delivery delays?  
- If we had to rationalize suppliers, **who should be prioritized for improvement vs replacement?**

---

## 🏗 Architecture & Pipeline

High-level flow:

```text
Synthetic Data Generation (Python)
            │
            ▼
   MySQL Relational Model
            │
   (Tables + Analytical Views)
            │
            ▼
 Exported Master View to CSV
            │
            ▼
  Tableau Public Dashboard
```

### Components

1. **Data Layer (MySQL)**
   - Normalized relational schema for suppliers, orders, shipments, ESG scores, and regions.
2. **Data Generation & Loading (Python)**
   - Script that creates realistic synthetic data with:
     - Supplier lead times
     - ESG scores by month
     - Shipments with delays by risk level
3. **Analytics Layer (SQL Views)**
   - Delivery performance metrics
   - ESG composite score
   - Supplier risk index
   - Flattened master view for Tableau
4. **Presentation Layer (Tableau Public)**
   - KPI cards
   - Supplier risk scatterplot
   - Drilldown interactions

---

## 🗄 Data Model

### Core Tables

```text
regions           -- geo-political regions & risk index
suppliers         -- supplier master data
products          -- material / SKU master
purchase_orders   -- PO header
po_lines          -- PO line items (product, quantity, price)
shipments         -- individual shipments against PO lines
esg_scores        -- time-series ESG scores per supplier
```

### Analytical Views

```text
vw_delivery_performance   -- shipment-level OTIF, delay, flags
vw_esg_composite          -- weighted ESG score (Env 50%, Soc 30%, Gov 20%)
vw_supplier_risk_score    -- combined risk score per supplier
vw_supply_chain_master    -- final flattened dataset for Tableau
```

---

## 📐 Key Metrics & Formulas

### 1. Delivery Performance

- **Delay (days)**  
  `delivery_date - expected_delivery_date`

- **On-Time Flag**  
  `1 if delivery_date <= expected_delivery_date else 0`

- **In-Full Flag**  
  `1 if delivered_qty >= ordered_qty else 0`

- **OTIF (On-Time In-Full) Flag**  
  `1 if (on_time_flag = 1 AND in_full_flag = 1) else 0`

### 2. ESG Composite Score

Weighted combination of E, S, and G components:

```text
ESG Composite = 0.5 * Environment
              + 0.3 * Social
              + 0.2 * Governance
```

### 3. Supplier Risk Score

The **final_risk_score** aggregates four dimensions:

- Normalized **average delivery delay**
- Normalized **delay variability**
- Inverted **ESG composite** (lower ESG ⇒ higher risk)
- **Region geo_risk_index** (geopolitical risk)

This produces a score ~0–1 where higher = riskier.

---

## 🧪 Data Generation (Python)

The `generate_data.py` script:

- Connects to MySQL using `mysql-connector-python`
- Reads base tables: `suppliers`, `regions`, `products`
- Generates:
  - **Purchase orders** over a 2–3 year period
  - **PO lines** with realistic price & volume ranges per category
  - **Shipments** with partial deliveries, varying delays, and transport modes
  - **ESG scores** monthly per supplier with:
    - Higher carbon intensity in higher-risk regions
    - Higher controversy probabilities in certain regions
- Inserts all data into MySQL with commits

> This approach simulates the type of dataset you’d get from a real ERP + ESG provider integration.

---

## 🧮 SQL Analytics Layer

### `vw_delivery_performance`

- Combines `shipments`, `po_lines`, and `purchase_orders`
- Adds:
  - `delay_days`
  - `on_time_flag`
  - `in_full_flag`
  - `otif_flag`
- Used for:
  - On-time%
  - OTIF%
  - Average delay by supplier, region, product, etc.

### `vw_esg_composite`

- Calculates weighted ESG composite score
- Makes it easy to trend ESG or join with operational metrics

### `vw_supplier_risk_score`

- Aggregated at supplier level
- Uses window functions (e.g., `NTILE`) to rank normalized metrics
- Produces the `final_risk_score` used in the dashboard

### `vw_supply_chain_master`

- Final flattened view combining:
  - Delivery performance
  - PO line economics (ordered_qty, unit_price, line_value)
  - Latest ESG metrics
  - Region risk
  - Supplier risk score
- Exported as CSV for Tableau Public.

---

## 📊 Tableau Dashboard Design

### 1. KPI Ribbon (Executive Summary)

- **On-Time Delivery %**
- **OTIF % (On-Time In-Full)**
- **Average Delay Days**
- **Average ESG Composite Score**

These KPIs provide a quick health check of supply chain performance and ESG posture.

---

### 2. Supplier Risk Scatterplot

A bubble chart with:

- **X-axis:** Supplier On-Time %  
- **Y-axis:** ESG Composite Score  
- **Color:** Final Risk Score (gradient from lower to higher risk)  
- **Size:** Spend / Line Value  

#### What it reveals:

- Suppliers that are:
  - High spend, low ESG, and low on-time → **priority risk hotspots**
  - High ESG but poor on-time → **operational improvement targets**
  - High ESG and high on-time → **strategic partners**

Tooltips show:

- Supplier name  
- On-time %  
- ESG score  
- Risk score  
- Average delay  
- Spend  
- Region & country  

---

## 🔍 Example Insights

Some example questions this dashboard can answer:

1. **“Which 3 suppliers represent the highest combination of spend and risk?”**  
   → Large bubbles with high risk color.

2. **“Are high-risk regions also driving more delays?”**  
   → Filter by region and compare average delay.

3. **“Do suppliers with higher ESG scores also deliver more reliably?”**  
   → Correlation between Y-axis (ESG) and X-axis (On-Time%).

4. **“Where should we focus supplier development or diversification efforts?”**  
   → Suppliers in the mid-to-high risk band with significant spend.

---

## 🧱 Repository Structure

Suggested GitHub layout:

```text
esg-supply-chain-risk-dashboard/
│
├── sql/
│   ├── 01_create_tables.sql
│   ├── 02_insert_seed_data.sql
│   ├── 03_create_analytics_views.sql
│
├── python/
│   ├── generate_data.py         # synthetic data generator
│   └── requirements.txt
│
├── data/
│   ├── vw_supply_chain_master.csv   # exported dataset for Tableau
│
├── docs/
│   ├── esg_supply_chain_dashboard.png  # dashboard screenshot
│
└── README.md
```

Feel free to adjust to your personal style.

---

## 🧰 How to Reproduce

### 1️⃣ Clone the Repository

```bash
git clone https://github.com/<your-username>/esg-supply-chain-risk-dashboard.git
cd esg-supply-chain-risk-dashboard
```

### 2️⃣ Setup MySQL Database

```sql
CREATE DATABASE esg_supply_chain;
USE esg_supply_chain;

-- Run all scripts from /sql to create tables and views
```

### 3️⃣ Create & Activate Python Environment

```bash
python -m venv venv
source venv/bin/activate   # or venv\Scripts\activate on Windows
pip install -r python/requirements.txt
```

### 4️⃣ Generate Data

Update DB credentials inside `python/generate_data.py` and run:

```bash
python python/generate_data.py
```

### 5️⃣ Export Final View for Tableau

In MySQL:

```sql
SELECT * FROM vw_supply_chain_master;
```

Export results as `data/vw_supply_chain_master.csv`.

### 6️⃣ Build / View Dashboard in Tableau Public

- Open Tableau Public Desktop
- Connect to **Text File**
- Use `data/vw_supply_chain_master.csv`
- Recreate or explore the ESG & Supply Chain Risk dashboard.

---

## 🔮 Possible Extensions

Some ideas to extend this project further:

- Add **geospatial map** of suppliers by region and risk.
- Add **what-if parameters** (e.g., “drop this supplier” → impact on risk & spend).
- Include **scenario analysis** for:
  - ESG regulation tightening
  - Regional instability
- Integrate real ESG datasets if available.
- Add **forecasting** for lead times or delays using time-series models.

---

## 🧑‍💻 About the Author

**Ayush Mishra**  
Data Science & Analytics Enthusiast  

- GitHub: [@ayush-mishra7](https://github.com/ayush-mishra7)
- LinkedIn: *(add your profile link here)*

---

## 📄 License

This project is open-sourced under the **MIT License**.  
Feel free to use it as a template for your own analytics projects, portfolios, or experimentation.
