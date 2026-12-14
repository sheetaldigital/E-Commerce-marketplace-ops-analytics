## E-Commerce Marketplace Operations & Customer Retention Analytics

An end-to-end data analytics project evaluating how fulfillment delays, regional carrier transit bottleneck, and payment methods impact customer satisfaction (CSAT) and 90-day repeat purchasing across **68,905 marketplace orders** and **65,336 unique customers**.

##  Business Problem ##
E-Commerce marketplaces rely on timely delivery and smooth checkout experiences to turn one-time buyers into repeat customers. This project investigates four core operational questions:
1. **Delivery SLA Impact:** How severely do late deliveries degrade customer review scores and 90-day retention?
2. **Fulfillment Bottlenecks:** Are regional delays driven by slow seller dispatch or long-haul carrier transit?
3. **Payment Friction:** Which payment method experience the highest order cancellation and unavailability rates?
4. **Customer Segmentation (RFM):** Which high-value or delay-impacted customer cohorts require targeted retention outreach?

## Tech Stack & Architecture ##
* **Database:** MYSQL 8.0 (relational schema, data cleaning views, order/payment aggregations )
* **Data Processing & Feature Engineering:** Python 3 (Pandas, Numpy, SQLAlchemy/PyMysql) - engineered SLA delay buckets, capped outlier delays, and built customer-level RFM cohorts.
* **Data Quality & Reconciliation:** Google sheets (Marketplace_ops_Sanity_Check.xlsx) - cross-layer audit verifying row counts, GMV totals, and KPI parity across SQL, Python, and Power BI.
* **PowerBI and Data Visualization:** Power BI desktop('marketplace_ops_dashboard.pbix') - 3-table star schema with a dedicated '_Measures' DAX table across 4 interactive report pages.

```text
MySQL 8.0 (Views) ---> Python (Pandas/Numpy ETL & RFM) ---> CSV extracts
                                                               -> Google sheets Reconciliation
                                                               (Audit Parity: $10,652,377.90 GMV)
                                                               -> Power BI 4-page Dashboard
                                                               (DAX Star Schema & Visuals)
```
