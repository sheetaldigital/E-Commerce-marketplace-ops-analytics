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
## Dashboard Overview
1. **Executive Overview:** High-level KPIs ($10.65M Delivered GMV, 4.16 Avg Review, 91.89% On-Time Rate), 2016–2018 monthly GMV trends, and state-level revenue distribution.
![Executive Overview](Dashboard/page1_executive_overview.png)

2. **Delivery Delays & CSAT:** Review score decay, detractor share, and 90-day repeat rates segmented across 5 delivery SLA tiers (`Early` to `Severe Delay >7d`).
![Delivery Delays & CSAT](Dashboard/page2_Delivery%20Delays%20&%20CSAT)

3. **Regional Fulfillment:** State-by-state breakdown comparing seller dispatch days against carrier transit days to isolate logistics bottlenecks.
![Regional Fulfillment](Dashboard/page3_regional_fulfillment)

4. **Payments & RFM:** Cancellation rates by primary payment type alongside customer volume, revenue, and delay exposure across 5 RFM segments.
![Payments & RFM](Dashboard/page4_Payments_and_RFM)
