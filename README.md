# Olist E-Commerce Sales Analysis (SQL + Power BI)

An analysis of about 100,000 orders from a Brazilian e-commerce marketplace (2016-2018): how revenue grew, which categories drive it, and how late deliveries affect customer reviews. SQL answers the questions; Power BI presents the results.

## Key findings

- **Revenue peaked in November 2017.** Delivered orders rose from 750 in January 2017 to 7,289 in November 2017 (987,765 BRL, about 1.6x October). The spike likely reflects Black Friday, but the data alone does not prove it.
- **Late deliveries hurt reviews.** About 8% of delivered orders arrived after the estimated date. They average a review score of 2.57, against 4.29 for on-time orders (a 1.72 point gap). This is an association, not proof of cause.
- **Three categories lead revenue.** health_beauty (1.23M BRL), watches_gifts (1.17M BRL) and bed_bath_table (1.02M BRL) are the top three.
- **Very few customers come back.** Only 3.0% of unique customers (2,801 of 93,358) placed more than one order.
- **Slow does not mean often late.** Roraima has the longest average delivery time (29.3 days) but 12.2% late orders, while Alagoas (24.5 days) has 23.9% late. Rio de Janeiro, with 12,350 orders, has 13.5% late. The delivery estimate matters as much as raw speed.
- **Credit cards dominate payments:** 78.3% of payment value, followed by boleto (17.9%).

## Dashboard

The dashboard has three pages and covers delivered orders from January 2017 to August 2018 (13.18M BRL revenue, 96,211 orders). A year slicer and a state slicer filter all pages, and the buttons in the header switch between them.

**Overview:** revenue, orders, average review score and late delivery rate, monthly revenue, the top 10 categories and revenue in the 10 busiest states.

![Overview page](images/dashboard_overview.png)

**Delivery:** average delivery time (12.5 days), late delivery rate by month and by state against a 5% reference line, and the review score of on-time versus late orders (4.3 against 2.6).

![Delivery page](images/dashboard_delivery.png)

**Customers:** unique customers by month, repeat customers (3.0% placed a second order) and orders by payment method.

![Customers page](images/dashboard_customers.png)

The report also has a phone layout for the Power BI mobile app. It stacks the same visuals in one column under a compact header.

<img src="images/dashboard_mobile_overview.png" alt="Overview page, phone layout" width="260">

## Business recommendations

1. **Improve delivery estimates and logistics in states with high late rates**, such as Alagoas (23.9% late) and Maranhao (19.7% late). Late orders score 1.7 points lower, so fewer missed dates should lift satisfaction.
2. **Invest in retention after the first purchase.** With only 3% repeat customers, follow-up offers, loyalty points or review-based reminders leave a lot of room to grow.
3. **Prepare capacity before the November peak.** Order volume jumped about 1.6x in one month, which is when delivery delays are most likely.

## Business questions

1. How does revenue change month by month, and when is the peak?
2. Which product categories bring in the most revenue?
3. Do late deliveries lower review scores?
4. What share of customers buy again?
5. Which regions sell a lot but deliver slowly?
6. How do customers pay?

## Dataset and tools

- Data: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle (CC BY-NC-SA 4.0). The CSV files are not included in this repository.
- Tools: MySQL (XAMPP), phpMyAdmin, Power BI Desktop, GitHub.
- Currency: all amounts are in Brazilian reais (BRL). Revenue is the sum of item price; freight is excluded.

## Data cleaning notes

- Only orders with status `delivered` are counted (96,478 of 99,441, about 97%).
- Monthly trends use January 2017 to August 2018. 2016 has only three sparse months (at most 265 orders), and September-October 2018 have no delivered orders.
- 610 of 32,951 products (1.85%) have no category. The join to the translation table drops them from category results.
- The reviews table imported 99,223 of 99,224 rows (one row skipped). Some orders have several reviews, so the review analysis counts one row per review.
- Payment analysis covers all orders, and order counts overlap between payment types because one order can use several.
- Category ranking differs slightly by period: over the full data, `toys` is 10th; limited to January 2017 - August 2018, `garden_tools` takes 10th place (the two are within 0.5% of each other).

## How to reproduce

1. Download the CSV files from Kaggle into a `data/` folder.
2. Start MySQL in XAMPP and run `mysql -u root --local-infile=1 < sql/01_schema_import.sql` to create the tables and load the data.
3. Run the queries in `sql/02_analysis.sql` (phpMyAdmin or the mysql client). Each query has its findings in a comment.
4. Open `powerbi/olist_dashboard.pbix`. It reads the CSV files directly, so if the file paths differ on your machine, update them under Transform data > Data source settings.

The Power BI model joins orders, order items, customers, reviews, payments, products and the category translation table. The payments table (`olist_order_payments_dataset.csv`) is also loaded from the `data/` folder. The main measures are:

```
Revenue = CALCULATE(SUM(olist_order_items_dataset[price]), olist_orders_dataset[order_status] = "delivered")
Orders = CALCULATE(DISTINCTCOUNT(olist_orders_dataset[order_id]), olist_orders_dataset[order_status] = "delivered")
Avg Review Score = CALCULATE(AVERAGE(olist_order_reviews_dataset[review_score]), olist_orders_dataset[order_status] = "delivered")
Late Delivery % = DIVIDE(
    CALCULATE(DISTINCTCOUNT(olist_orders_dataset[order_id]), olist_orders_dataset[Delivery Status] = "Late", olist_orders_dataset[order_status] = "delivered"),
    CALCULATE(DISTINCTCOUNT(olist_orders_dataset[order_id]), olist_orders_dataset[order_status] = "delivered", NOT(ISBLANK(olist_orders_dataset[Delivery Status])))
)
Avg Delivery Days = AVERAGEX(
    FILTER(olist_orders_dataset, olist_orders_dataset[order_status] = "delivered" && NOT(ISBLANK(olist_orders_dataset[order_delivered_customer_date]))),
    DATEDIFF(olist_orders_dataset[order_purchase_timestamp], olist_orders_dataset[order_delivered_customer_date], DAY)
)
Customers = CALCULATE(DISTINCTCOUNT(olist_orders_dataset[Customer Unique]), olist_orders_dataset[order_status] = "delivered")
Repeat Customers = COUNTROWS(FILTER(VALUES(olist_orders_dataset[Customer Unique]), CALCULATE(DISTINCTCOUNT(olist_orders_dataset[order_id]), olist_orders_dataset[order_status] = "delivered") > 1))
Repeat Customer % = DIVIDE([Repeat Customers], [Customers])
Payment Orders = CALCULATE(DISTINCTCOUNT(olist_order_payments_dataset[order_id]), olist_orders_dataset[order_status] = "delivered")
```

`Customer Unique` is a calculated column on the orders table that pulls `customer_unique_id` from the customers table, so one person with several orders counts once. `Month Start` is a calculated column, `DATE(YEAR(order_purchase_timestamp), MONTH(order_purchase_timestamp), 1)`, used as a continuous date axis in the monthly line charts. All pages filter out 2016, which has only a few hundred orders.

## Folder structure

- `sql/01_schema_import.sql`: creates the tables and imports the CSV files
- `sql/02_analysis.sql`: analysis queries with findings
- `powerbi/`: Power BI dashboard (`.pbix`)
- `images/`: screenshots of the three dashboard pages and the phone layout
