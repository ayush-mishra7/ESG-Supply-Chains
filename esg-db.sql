CREATE DATABASE esg_supply_chain;
USE esg_supply_chain;

CREATE TABLE regions (
    region_id INT AUTO_INCREMENT PRIMARY KEY,
    region_name VARCHAR(100) NOT NULL,
    region_group VARCHAR(50),
    geo_risk_index DECIMAL(5,2)
);

CREATE TABLE suppliers (
    supplier_id INT AUTO_INCREMENT PRIMARY KEY,
    supplier_name VARCHAR(255) NOT NULL,
    country VARCHAR(100) NOT NULL,
    region_id INT NOT NULL,
    tier INT DEFAULT 1,
    industry VARCHAR(100),
    lead_time_days INT,
    FOREIGN KEY (region_id) REFERENCES regions(region_id)
);

CREATE TABLE products (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    product_name VARCHAR(255) NOT NULL,
    category VARCHAR(100) NOT NULL,
    sub_category VARCHAR(100),
    unit_of_measure VARCHAR(20) DEFAULT 'UNIT'
);

CREATE TABLE purchase_orders (
    po_id INT AUTO_INCREMENT PRIMARY KEY,
    supplier_id INT NOT NULL,
    order_date DATE NOT NULL,
    expected_delivery_date DATE NOT NULL,
    currency VARCHAR(10) DEFAULT 'USD',
    incoterm VARCHAR(10),
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
);

CREATE TABLE po_lines (
    po_line_id INT AUTO_INCREMENT PRIMARY KEY,
    po_id INT NOT NULL,
    product_id INT NOT NULL,
    ordered_qty DECIMAL(18,2) NOT NULL,
    unit_price DECIMAL(18,4) NOT NULL,
    FOREIGN KEY (po_id) REFERENCES purchase_orders(po_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE shipments (
    shipment_id INT AUTO_INCREMENT PRIMARY KEY,
    po_line_id INT NOT NULL,
    ship_date DATE NOT NULL,
    delivery_date DATE NOT NULL,
    delivered_qty DECIMAL(18,2) NOT NULL,
    transport_mode VARCHAR(20),
    port_of_loading VARCHAR(100),
    port_of_discharge VARCHAR(100),
    FOREIGN KEY (po_line_id) REFERENCES po_lines(po_line_id)
);

CREATE TABLE esg_scores (
    esg_id INT AUTO_INCREMENT PRIMARY KEY,
    supplier_id INT NOT NULL,
    as_of_date DATE NOT NULL,
    environment_score DECIMAL(5,2) NOT NULL,
    social_score DECIMAL(5,2) NOT NULL,
    governance_score DECIMAL(5,2) NOT NULL,
    carbon_intensity DECIMAL(18,4),
    controversy_flag TINYINT(1),
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
);


INSERT INTO regions (region_name, region_group, geo_risk_index)
VALUES
('North America', 'AMER', 20.5),
('South America', 'AMER', 45.2),
('Europe', 'EMEA', 15.8),
('Middle East', 'EMEA', 60.1),
('Africa', 'EMEA', 72.4),
('South Asia', 'APAC', 55.3),
('East Asia', 'APAC', 28.6),
('Southeast Asia', 'APAC', 40.9);


INSERT INTO suppliers 
(supplier_name, country, region_id, tier, industry, lead_time_days)
VALUES
('Shenzhen Electronics Co.', 'China', 7, 1, 'Electronics', 28),
('Bangkok Plastics Ltd.', 'Thailand', 8, 1, 'Plastics', 35),
('Mumbai Textiles Works', 'India', 6, 1, 'Textiles', 40),
('Berlin Components GmbH', 'Germany', 3, 1, 'Electronics', 22),
('Warsaw Auto Parts', 'Poland', 3, 2, 'Automotive', 30),
('São Paulo Chemicals', 'Brazil', 2, 1, 'Chemicals', 45),
('Dallas Steel Inc.', 'USA', 1, 1, 'Metals', 20),
('Toronto Packaging Corp.', 'Canada', 1, 1, 'Packaging', 25),
('Istanbul Fabricators', 'Turkey', 4, 2, 'Industrial', 32),
('Dubai PolyManufacturing', 'UAE', 4, 1, 'Plastics', 26),
('Nairobi Agro Supplies', 'Kenya', 5, 2, 'Agriculture', 48),
('Lagos Industrial Metals', 'Nigeria', 5, 1, 'Metals', 55),
('Tokyo SmartDevices', 'Japan', 7, 1, 'Electronics', 18),
('Seoul Semiconductor', 'South Korea', 7, 1, 'Semiconductors', 16),
('Jakarta Food Ingredients', 'Indonesia', 8, 1, 'Food', 30),
('Hanoi Apparel Co.', 'Vietnam', 8, 1, 'Textiles', 33),
('Madrid Chemicals', 'Spain', 3, 1, 'Chemicals', 27),
('Rome Automotive', 'Italy', 3, 1, 'Automotive', 24),
('Johannesburg Steel', 'South Africa', 5, 1, 'Metals', 52),
('Cairo Plastics', 'Egypt', 5, 2, 'Plastics', 44);




INSERT INTO products
(product_name, category, sub_category, unit_of_measure)
VALUES
('Smartphone Displays', 'Electronics', 'Displays', 'UNIT'),
('Lithium Batteries', 'Electronics', 'Energy', 'UNIT'),
('HD Cameras', 'Electronics', 'Optics', 'UNIT'),
('Steel Rods', 'Metals', 'Construction', 'KG'),
('Aluminum Sheets', 'Metals', 'Construction', 'KG'),
('Cotton Fabric', 'Textiles', 'Raw Material', 'METER'),
('Polyester Yarn', 'Textiles', 'Raw Material', 'KG'),
('Food Preservative A', 'Chemicals', 'Additives', 'KG'),
('Plastic Resin', 'Plastics', 'Raw Material', 'KG'),
('Packaging Boxes', 'Packaging', 'Paper', 'UNIT'),
('Engine Bearings', 'Automotive', 'Components', 'UNIT'),
('Brake Pads', 'Automotive', 'Components', 'UNIT'),
('Crop Growth Additive', 'Agriculture', 'Fertilizer', 'KG'),
('Semiconductor Chipset', 'Semiconductors', 'IC', 'UNIT'),
('Wearable Sensors', 'Electronics', 'Sensors', 'UNIT');


DROP VIEW IF EXISTS vw_delivery_performance;

CREATE VIEW vw_delivery_performance AS
SELECT 
    s.shipment_id,
    pl.po_line_id,
    po.po_id,
    po.supplier_id,
    po.order_date,
    po.expected_delivery_date,
    s.ship_date,
    s.delivery_date,
    s.delivered_qty,
    pl.ordered_qty,
    pl.unit_price,
    s.transport_mode,
    s.port_of_loading,
    s.port_of_discharge,

    -- Delay
    DATEDIFF(s.delivery_date, po.expected_delivery_date) AS delay_days,

    -- On-time
    CASE 
        WHEN s.delivery_date <= po.expected_delivery_date 
        THEN 1 ELSE 0 
    END AS on_time_flag,

    -- In-Full
    CASE 
        WHEN s.delivered_qty >= pl.ordered_qty 
        THEN 1 ELSE 0 
    END AS in_full_flag,

    -- OTIF
    CASE
        WHEN s.delivery_date <= po.expected_delivery_date
             AND s.delivered_qty >= pl.ordered_qty
        THEN 1 ELSE 0
    END AS otif_flag

FROM shipments s
JOIN po_lines pl 
    ON pl.po_line_id = s.po_line_id
JOIN purchase_orders po 
    ON pl.po_id = po.po_id;




DROP VIEW IF EXISTS vw_esg_composite;

CREATE VIEW vw_esg_composite AS
SELECT
    e.supplier_id,
    e.as_of_date,
    e.environment_score,
    e.social_score,
    e.governance_score,
    e.carbon_intensity,
    e.controversy_flag,
    (
        0.5 * e.environment_score +
        0.3 * e.social_score +
        0.2 * e.governance_score
    ) AS esg_composite
FROM esg_scores e;



DROP VIEW IF EXISTS vw_supplier_risk_score;

CREATE VIEW vw_supplier_risk_score AS
SELECT
    s.supplier_id,
    s.supplier_name,
    r.region_name,
    r.geo_risk_index,

    AVG(dp.delay_days) AS avg_delay,
    STDDEV(dp.delay_days) AS delay_variability,

    esg.esg_composite,

    -- Normalized indices using NTILE (0–1 scale)
    (NTILE(100) OVER (ORDER BY AVG(dp.delay_days)) / 100) AS delay_index,
    (NTILE(100) OVER (ORDER BY STDDEV(dp.delay_days)) / 100) AS variability_index,
    (1 - NTILE(100) OVER (ORDER BY esg.esg_composite) / 100) AS esg_risk_index,
    (r.geo_risk_index / 100) AS region_risk_index,

    (
        0.40 * (NTILE(100) OVER (ORDER BY AVG(dp.delay_days)) / 100) +
        0.20 * (NTILE(100) OVER (ORDER BY STDDEV(dp.delay_days)) / 100) +
        0.20 * (1 - NTILE(100) OVER (ORDER BY esg.esg_composite) / 100) +
        0.20 * (r.geo_risk_index / 100)
    ) AS final_risk_score

FROM suppliers s
JOIN regions r 
    ON r.region_id = s.region_id
JOIN vw_delivery_performance dp 
    ON dp.supplier_id = s.supplier_id
JOIN (
    SELECT supplier_id, MAX(as_of_date) AS latest_date
    FROM vw_esg_composite
    GROUP BY supplier_id
) esg_latest
    ON esg_latest.supplier_id = s.supplier_id
JOIN vw_esg_composite esg
    ON esg.supplier_id = esg_latest.supplier_id
    AND esg.as_of_date = esg_latest.latest_date

GROUP BY s.supplier_id;




DROP VIEW IF EXISTS vw_supply_chain_master;

CREATE VIEW vw_supply_chain_master AS
SELECT
    dp.shipment_id,
    dp.po_line_id,
    dp.po_id,
    dp.supplier_id,
    dp.order_date,
    dp.expected_delivery_date,
    dp.ship_date,
    dp.delivery_date,
    dp.delivered_qty,
    dp.ordered_qty,
    dp.unit_price,
    dp.delay_days,
    dp.on_time_flag,
    dp.in_full_flag,
    dp.otif_flag,
    dp.transport_mode,
    dp.port_of_loading,
    dp.port_of_discharge,

    (dp.ordered_qty * dp.unit_price) AS line_value,

    esg.esg_composite,
    esg.carbon_intensity,
    esg.controversy_flag,

    sup.supplier_name,
    sup.country,
    r.region_name,
    r.geo_risk_index,

    prs.final_risk_score

FROM vw_delivery_performance dp
LEFT JOIN suppliers sup 
    ON sup.supplier_id = dp.supplier_id
LEFT JOIN regions r 
    ON r.region_id = sup.region_id
LEFT JOIN vw_esg_composite esg
    ON esg.supplier_id = dp.supplier_id
    AND esg.as_of_date = (
        SELECT MAX(as_of_date)
        FROM vw_esg_composite e2
        WHERE e2.supplier_id = dp.supplier_id
    )
LEFT JOIN vw_supplier_risk_score prs
    ON prs.supplier_id = dp.supplier_id;





SELECT * FROM vw_supply_chain_master;