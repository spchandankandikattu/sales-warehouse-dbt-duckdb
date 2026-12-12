"""Generates the raw source tables for a fictional Indian D2C home-goods store (2023-2025) as CSV seeds.

The data is generated (no company shares real order data publicly), but it is built to behave like real data:
seasonality (Diwali spike), repeat buyers, cancellations and returns, payment splits (UPI, card, COD), price
changes, and a few deliberate data quality problems that the staging models have to clean:
  - emails in mixed case with spaces, duplicate customer rows
  - order status written in different cases ("Delivered", "delivered ")
  - some payments recorded in paise instead of rupees
"""
import random
from datetime import date, timedelta

import numpy as np
import pandas as pd

rng = np.random.default_rng(42)
random.seed(42)
OUT = "seeds"

cities = {"Hyderabad": "Telangana", "Vijayawada": "Andhra Pradesh", "Eluru": "Andhra Pradesh", "Bengaluru": "Karnataka",
          "Chennai": "Tamil Nadu", "Mumbai": "Maharashtra", "Pune": "Maharashtra", "Delhi": "Delhi", "Kolkata": "West Bengal",
          "Visakhapatnam": "Andhra Pradesh", "Jaipur": "Rajasthan", "Kochi": "Kerala"}
first = ["Aarav", "Vivaan", "Aditya", "Sai", "Arjun", "Ananya", "Diya", "Lakshmi", "Priya", "Sneha", "Rahul", "Kiran",
         "Divya", "Ravi", "Meena", "Suresh", "Pooja", "Harsha", "Naveen", "Keerthi"]
last = ["Reddy", "Sharma", "Rao", "Naidu", "Iyer", "Patel", "Gupta", "Kumar", "Varma", "Chowdary", "Menon", "Das"]

# customers
n_cust = 3000
signup = [date(2023, 1, 1) + timedelta(days=int(d)) for d in rng.integers(0, 1000, n_cust)]
city = rng.choice(list(cities), n_cust, p=np.array([14, 6, 3, 12, 9, 11, 7, 12, 7, 5, 6, 8]) / 100)
cust = pd.DataFrame({"customer_id": range(1, n_cust + 1),
                     "first_name": rng.choice(first, n_cust), "last_name": rng.choice(last, n_cust),
                     "city": city, "state": [cities[c] for c in city], "signup_date": signup,
                     "acquisition_channel": rng.choice(["instagram", "google_ads", "organic", "referral", "marketplace"], n_cust, p=[.3, .25, .2, .1, .15])})
cust["email"] = [f"{f}.{l}{i}@example.com" for f, l, i in zip(cust.first_name, cust.last_name, cust.customer_id)]
messy = rng.random(n_cust) < .1
cust.loc[messy, "email"] = "  " + cust.loc[messy, "email"].str.upper() + " "
dups = cust.sample(40, random_state=1).assign(signup_date=lambda d: d["signup_date"] + timedelta(days=1))
cust = pd.concat([cust, dups]).sample(frac=1, random_state=2)

# products
cats = {"Bedding": [("Cotton bedsheet king", 1499), ("Pillow covers set of 2", 399), ("Comforter double", 2999), ("Mattress protector", 899)],
        "Kitchen": [("Steel water bottle 1L", 549), ("Non-stick tawa", 1199), ("Glass storage jars set", 799), ("Spice rack", 649)],
        "Decor": [("Brass diya set", 699), ("Wall clock wooden", 1299), ("Cushion covers set of 5", 999), ("Table lamp", 1899)],
        "Bath": [("Bath towel set", 1099), ("Bath mat anti-slip", 499), ("Bathroom organiser", 749)],
        "Storage": [("Foldable storage box", 449), ("Shoe rack 4 tier", 1599), ("Wardrobe organiser", 899)]}
prods, pid = [], 1
for cat, items in cats.items():
    for name, price in items:
        prods.append({"product_id": pid, "product_name": name, "category": cat, "list_price": price,
                      "unit_cost": round(price * rng.uniform(.38, .55)), "launched_on": date(2023, 1, 1) + timedelta(days=int(rng.integers(0, 300)))})
        pid += 1
prod = pd.DataFrame(prods)

# orders
orders, items, payments = [], [], []
oid = 1
start, end = date(2023, 1, 1), date(2025, 12, 31)
for day in pd.date_range(start, end):
    d = day.date()
    season = 1 + 1.6 * np.exp(-((d.timetuple().tm_yday - 305) / 12) ** 2) + 0.25 * (d.month == 12)  # Diwali + Dec
    growth = 1 + (d - start).days / 900
    for _ in range(rng.poisson(9 * season * growth)):
        c = int(rng.integers(1, n_cust + 1))
        if signup[c - 1] > d:
            continue
        status = rng.choice(["Delivered", "delivered ", "DELIVERED", "Cancelled", "Returned", "Shipped"], p=[.62, .1, .08, .08, .06, .06])
        if (end - d).days > 10 and status == "Shipped":
            status = "Delivered"
        orders.append({"order_id": oid, "customer_id": c, "order_date": d, "status": status,
                       "coupon_code": rng.choice(["", "", "", "WELCOME10", "DIWALI20", "FLAT100"]) if d.month in (10, 11) else rng.choice(["", "", "WELCOME10"])})
        total = 0
        for p in rng.choice(prod.product_id, rng.integers(1, 4), replace=False):
            row = prod[prod.product_id == p].iloc[0]
            price = round(row.list_price * (0.85 if d.month in (10, 11) else 1.0) * (1.08 if d.year >= 2025 else 1.0))
            qty = int(rng.choice([1, 1, 1, 2, 3]))
            items.append({"order_item_id": len(items) + 1, "order_id": oid, "product_id": int(p), "quantity": qty, "unit_price": price})
            total += qty * price
        disc = {"WELCOME10": .1 * total, "DIWALI20": .2 * total, "FLAT100": 100}.get(orders[-1]["coupon_code"], 0)
        shipping = 0 if total >= 999 else 79
        amount = round(total - disc + shipping, 2)
        method = rng.choice(["upi", "card", "cod", "netbanking", "wallet"], p=[.48, .22, .18, .07, .05])
        if orders[-1]["status"] != "Cancelled" or method != "cod":
            paise = rng.random() < .03
            payments.append({"payment_id": len(payments) + 1, "order_id": oid, "payment_method": method,
                             "amount": round(amount * 100) if paise else amount, "currency_unit": "paise" if paise else "INR"})
        oid += 1

pd.DataFrame(cust).to_csv(f"{OUT}/raw_customers.csv", index=False)
prod.to_csv(f"{OUT}/raw_products.csv", index=False)
pd.DataFrame(orders).to_csv(f"{OUT}/raw_orders.csv", index=False)
pd.DataFrame(items).to_csv(f"{OUT}/raw_order_items.csv", index=False)
pd.DataFrame(payments).to_csv(f"{OUT}/raw_payments.csv", index=False)
print(f"customers {len(cust)}, products {len(prod)}, orders {len(orders)}, items {len(items)}, payments {len(payments)}")
