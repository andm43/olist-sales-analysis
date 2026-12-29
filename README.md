# Olist E-Commerce Sales Analysis (SQL + Power BI)

An analysis of about 100,000 orders from a Brazilian e-commerce marketplace (2016-2018): how revenue grew, which categories drive it, and how late deliveries affect customer reviews. SQL answers the questions; Power BI presents the results.

Ringkasan dalam Bahasa Indonesia: [lihat bagian bawah](#ringkasan-bahasa-indonesia).

## Key findings

- **Revenue peaked in November 2017.** Delivered orders rose from 750 in January 2017 to 7,289 in November 2017 (987,765 BRL, about 1.6x October). The spike likely reflects Black Friday, but the data alone does not prove it.
- **Late deliveries hurt reviews.** About 8% of delivered orders arrived after the estimated date. They average a review score of 2.57, against 4.29 for on-time orders (a 1.72 point gap). This is an association, not proof of cause.
- **Three categories lead revenue.** health_beauty (1.23M BRL), watches_gifts (1.17M BRL) and bed_bath_table (1.02M BRL) are the top three.
- **Very few customers come back.** Only 3.0% of unique customers (2,801 of 93,358, delivered orders across the full period including 2016) placed more than one order. The dashboard excludes 2016 and shows 2,789 of 93,104, also 3.0%.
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

## Next step: predicting late deliveries

A low review arrives after the order is already late. In a follow-up project, [Olist Late Delivery Prediction](https://github.com/andm43/olist-late-delivery), I test whether late orders can be spotted when the customer places them. It uses PostgreSQL, scikit-learn and a [Streamlit dashboard](https://andm43-olist-late-delivery.streamlit.app).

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

## Ringkasan (Bahasa Indonesia)

Analisis sekitar 100.000 pesanan dari marketplace e-commerce Brasil (2016-2018): bagaimana pendapatan tumbuh, kategori apa yang paling laku, dan apakah keterlambatan pengiriman memengaruhi ulasan pelanggan. Pertanyaannya dijawab dengan SQL, hasilnya disajikan di dashboard Power BI.

### Temuan utama

- **Puncak pendapatan di November 2017.** Pesanan terkirim naik dari 750 (Januari 2017) menjadi 7.289 (November 2017), dengan pendapatan 987.765 BRL, sekitar 1,6 kali bulan Oktober. Kemungkinan karena Black Friday, tapi data ini saja tidak bisa membuktikannya.
- **Pesanan terlambat mendapat ulasan lebih rendah.** Sekitar 8% pesanan terkirim datang setelah tanggal estimasi. Rata-rata skor ulasannya 2,57, sedangkan pesanan tepat waktu 4,29. Ini hubungan, belum tentu sebab-akibat.
- **Tiga kategori teratas:** health_beauty (1,23 juta BRL), watches_gifts (1,17 juta BRL), dan bed_bath_table (1,02 juta BRL).
- **Sedikit pelanggan yang kembali.** Hanya 3,0% pelanggan unik yang memesan lebih dari sekali.
- **Lama tidak sama dengan sering terlambat.** Roraima punya rata-rata pengiriman paling lama (29,3 hari) tapi hanya 12,2% terlambat, sedangkan Alagoas (24,5 hari) terlambat 23,9%. Akurasi estimasi sama pentingnya dengan kecepatan.
- **Kartu kredit mendominasi pembayaran:** 78,3% dari nilai pembayaran, disusul boleto (17,9%).

### Dashboard

Tiga halaman, mencakup pesanan terkirim Januari 2017 sampai Agustus 2018 (pendapatan 13,18 juta BRL, 96.211 pesanan). Slicer tahun dan negara bagian berlaku di semua halaman.

- **Overview:** pendapatan, jumlah pesanan, rata-rata skor ulasan, persentase terlambat, tren bulanan, 10 kategori teratas, dan 10 negara bagian tersibuk.
- **Delivery:** rata-rata lama pengiriman (12,5 hari), persentase terlambat per bulan dan per negara bagian, serta skor ulasan pesanan tepat waktu dan terlambat.
- **Customers:** pelanggan unik per bulan, pelanggan yang kembali, dan metode pembayaran.

Dashboard juga punya tampilan khusus ponsel untuk aplikasi Power BI mobile.

### Rekomendasi

1. Perbaiki estimasi dan logistik di negara bagian dengan tingkat keterlambatan tinggi, seperti Alagoas (23,9%) dan Maranhao (19,7%).
2. Fokus mempertahankan pelanggan setelah pembelian pertama, misalnya lewat penawaran lanjutan atau program poin, karena pelanggan yang kembali baru 3%.
3. Siapkan kapasitas pengiriman sebelum puncak November, saat volume pesanan naik sekitar 1,6 kali dalam sebulan.

### Proyek lanjutan

Ulasan buruk baru masuk setelah pesanan terlambat. Di proyek [Prediksi Keterlambatan Olist](https://github.com/andm43/olist-late-delivery), saya menguji apakah risiko terlambat bisa diketahui sejak pesanan dibuat.

Detail teknis (query SQL, rumus DAX, dan cara menjalankan ulang) ada di versi bahasa Inggris di atas.
