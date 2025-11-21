import random
from datetime import datetime, timedelta

import mysql.connector

DB_CONFIG = {
    "host": "127.0.0.1",
    "user": "root",
    "password": "ayush123",   # <-- put your MySQL root password
    "database": "esg_supply_chain",
}

# how big you want it
NUM_PURCHASE_ORDERS = 3000          # will give ~30k+ rows total
MIN_LINES_PER_PO = 1
MAX_LINES_PER_PO = 5
MIN_SHIPMENTS_PER_LINE = 1
MAX_SHIPMENTS_PER_LINE = 3

START_DATE = datetime(2022, 1, 1)
END_DATE = datetime(2024, 12, 31)


def random_date(start: datetime, end: datetime) -> datetime:
    """Random datetime between start and end."""
    delta = end - start
    offset = random.randint(0, delta.days)
    return start + timedelta(days=offset)


def connect_db():
    return mysql.connector.connect(**DB_CONFIG)



def load_suppliers(cursor):
    cursor.execute(
        """
        SELECT s.supplier_id, s.lead_time_days, r.geo_risk_index
        FROM suppliers s
        JOIN regions r ON s.region_id = r.region_id
        """
    )
    rows = cursor.fetchall()
    suppliers = []
    for supplier_id, lead_time_days, geo_risk_index in rows:
        suppliers.append(
            {
                "supplier_id": supplier_id,
                "lead_time_days": lead_time_days or 30,
                "geo_risk_index": float(geo_risk_index or 50),
            }
        )
    return suppliers


def load_products(cursor):
    cursor.execute(
        """
        SELECT product_id, category
        FROM products
        """
    )
    rows = cursor.fetchall()
    products = []
    for product_id, category in rows:
        products.append({"product_id": product_id, "category": category})
    return products



def generate_purchase_orders(cursor, suppliers):
    print("Generating purchase_orders...")
    po_records = []

    for _ in range(NUM_PURCHASE_ORDERS):
        supplier = random.choice(suppliers)
        order_date = random_date(START_DATE, END_DATE)

        # base lead time from supplier + small random noise
        noise_days = random.randint(-5, 10)
        expected = order_date + timedelta(
            days=max(5, supplier["lead_time_days"] + noise_days)
        )

        # currency by region (simple rule)
        currency = random.choice(["USD", "EUR", "INR", "CNY"])

        incoterm = random.choice(["FOB", "CIF", "DAP", "EXW"])

        po_records.append(
            (
                supplier["supplier_id"],
                order_date.date(),
                expected.date(),
                currency,
                incoterm,
            )
        )

    insert_sql = """
        INSERT INTO purchase_orders
        (supplier_id, order_date, expected_delivery_date, currency, incoterm)
        VALUES (%s, %s, %s, %s, %s)
    """
    cursor.executemany(insert_sql, po_records)
    print(f"Inserted {cursor.rowcount} purchase_orders")


def get_all_po_ids(cursor):
    cursor.execute("SELECT po_id, supplier_id, expected_delivery_date FROM purchase_orders")
    rows = cursor.fetchall()
    po_list = []
    for po_id, supplier_id, expected_delivery_date in rows:
        po_list.append(
            {
                "po_id": po_id,
                "supplier_id": supplier_id,
                "expected_delivery_date": expected_delivery_date,
            }
        )
    return po_list



def generate_po_lines(cursor, po_list, products):
    print("Generating po_lines...")
    line_records = []

    # price ranges by category
    price_ranges = {
        "Electronics": (50, 500),
        "Metals": (0.5, 3),
        "Textiles": (1, 10),
        "Chemicals": (2, 20),
        "Plastics": (1, 5),
        "Packaging": (0.1, 2),
        "Automotive": (20, 200),
        "Agriculture": (0.5, 5),
        "Semiconductors": (100, 800),
    }

    for po in po_list:
        num_lines = random.randint(MIN_LINES_PER_PO, MAX_LINES_PER_PO)
        chosen_products = random.sample(products, k=min(num_lines, len(products)))

        for prod in chosen_products:
            cat = prod["category"]
            low, high = price_ranges.get(cat, (5, 50))

            ordered_qty = round(random.uniform(100, 5000), 2)
            unit_price = round(random.uniform(low, high), 4)

            line_records.append(
                (po["po_id"], prod["product_id"], ordered_qty, unit_price)
            )

    insert_sql = """
        INSERT INTO po_lines
        (po_id, product_id, ordered_qty, unit_price)
        VALUES (%s, %s, %s, %s)
    """
    cursor.executemany(insert_sql, line_records)
    print(f"Inserted {cursor.rowcount} po_lines")


def get_po_lines_with_po_info(cursor):
    cursor.execute(
        """
        SELECT pl.po_line_id,
               pl.ordered_qty,
               po.order_date,
               po.expected_delivery_date,
               po.supplier_id,
               r.geo_risk_index
        FROM po_lines pl
        JOIN purchase_orders po ON pl.po_id = po.po_id
        JOIN suppliers s ON po.supplier_id = s.supplier_id
        JOIN regions r ON s.region_id = r.region_id
        """
    )
    rows = cursor.fetchall()
    po_lines = []
    for (
        po_line_id,
        ordered_qty,
        order_date,
        expected_delivery_date,
        supplier_id,
        geo_risk_index,
    ) in rows:
        po_lines.append(
            {
                "po_line_id": po_line_id,
                "ordered_qty": float(ordered_qty),
                "order_date": order_date,
                "expected_delivery_date": expected_delivery_date,
                "supplier_id": supplier_id,
                "geo_risk_index": float(geo_risk_index or 50),
            }
        )
    return po_lines




def generate_shipments(cursor, po_lines):
    print("Generating shipments...")
    shipment_records = []

    for pl in po_lines:
        shipments_count = random.randint(
            MIN_SHIPMENTS_PER_LINE, MAX_SHIPMENTS_PER_LINE
        )

        remaining_qty = pl["ordered_qty"]

        # base risk factor: higher geo_risk_index => more delay / split shipments
        risk = pl["geo_risk_index"] / 100.0

        for i in range(shipments_count):
            if i == shipments_count - 1:
                delivered_qty = max(0.0, round(remaining_qty, 2))
            else:
                delivered_qty = max(
                    0.0, round(remaining_qty * random.uniform(0.2, 0.6), 2)
                )
            remaining_qty -= delivered_qty

            # Shipping date after order date
            ship_date = pl["order_date"] + timedelta(
                days=random.randint(3, 20)
            )

            # Delay distribution: high-risk regions have bigger positive delays
            base_delay = random.randint(-2, 5)  # days
            extra_delay = int(random.random() * 15 * risk)
            total_delay = max(-3, base_delay + extra_delay)

            delivery_date = pl["expected_delivery_date"] + timedelta(
                days=total_delay
            )

            transport_mode = random.choices(
                ["sea", "road", "air"],
                weights=[0.6, 0.25, 0.15],
            )[0]

            port_loading = random.choice(
                ["Shanghai", "Mumbai", "Hamburg", "Rotterdam", "Dubai", "LA", "NYC"]
            )
            port_discharge = random.choice(
                ["LA", "NYC", "Rotterdam", "Felixstowe", "Singapore", "Mumbai"]
            )

            shipment_records.append(
                (
                    pl["po_line_id"],
                    ship_date,
                    delivery_date,
                    delivered_qty,
                    transport_mode,
                    port_loading,
                    port_discharge,
                )
            )

    insert_sql = """
        INSERT INTO shipments
        (po_line_id, ship_date, delivery_date, delivered_qty,
         transport_mode, port_of_loading, port_of_discharge)
        VALUES (%s, %s, %s, %s, %s, %s, %s)
    """
    cursor.executemany(insert_sql, shipment_records)
    print(f"Inserted {cursor.rowcount} shipments")



def generate_esg_scores(cursor, suppliers):
    print("Generating esg_scores...")
    esg_records = []

    # monthly snapshots from Jan 2023 to Dec 2024
    start = datetime(2023, 1, 1)
    end = datetime(2024, 12, 31)
    current = start

    date_list = []
    while current <= end:
        date_list.append(current.date())
        # go to next month
        if current.month == 12:
            current = datetime(current.year + 1, 1, 1)
        else:
            current = datetime(current.year, current.month + 1, 1)

    for sup in suppliers:
        risk = sup["geo_risk_index"] / 100.0
        # base score slightly lower for high-risk regions
        base_env = 80 - 20 * risk
        base_soc = 78 - 15 * risk
        base_gov = 82 - 10 * risk

        for as_of in date_list:
            env = max(
                20.0,
                min(95.0, random.gauss(base_env, 5 + 10 * risk)),
            )
            soc = max(
                20.0,
                min(95.0, random.gauss(base_soc, 5 + 8 * risk)),
            )
            gov = max(
                20.0,
                min(95.0, random.gauss(base_gov, 4 + 6 * risk)),
            )

            # higher risk -> higher carbon intensity
            carbon_intensity = round(random.uniform(0.5, 2.0) * (1 + risk), 4)

            # rare controversies, more likely with high risk
            controversy_flag = 1 if random.random() < 0.05 + 0.15 * risk else 0

            esg_records.append(
                (
                    sup["supplier_id"],
                    as_of,
                    round(env, 2),
                    round(soc, 2),
                    round(gov, 2),
                    carbon_intensity,
                    controversy_flag,
                )
            )

    insert_sql = """
        INSERT INTO esg_scores
        (supplier_id, as_of_date,
         environment_score, social_score, governance_score,
         carbon_intensity, controversy_flag)
        VALUES (%s, %s, %s, %s, %s, %s, %s)
    """
    cursor.executemany(insert_sql, esg_records)
    print(f"Inserted {cursor.rowcount} esg_scores")




def main():
    conn = connect_db()
    cursor = conn.cursor()

    try:
        # load lookup data
        suppliers = load_suppliers(cursor)
        products = load_products(cursor)
        print(f"Loaded {len(suppliers)} suppliers, {len(products)} products")

        # generate purchase_orders
        generate_purchase_orders(cursor, suppliers)
        conn.commit()

        # get back all POs with IDs
        po_list = get_all_po_ids(cursor)
        print(f"Loaded {len(po_list)} purchase_orders from DB")

        # generate po_lines
        generate_po_lines(cursor, po_list, products)
        conn.commit()

        # gather po_lines + po info
        po_lines = get_po_lines_with_po_info(cursor)
        print(f"Loaded {len(po_lines)} po_lines with PO info")

        # generate shipments
        generate_shipments(cursor, po_lines)
        conn.commit()

        # generate esg_scores
        generate_esg_scores(cursor, suppliers)
        conn.commit()

        print("Data generation complete.")

    finally:
        cursor.close()
        conn.close()


if __name__ == "__main__":
    main()
