-- Olist e-commerce analysis (MySQL)
-- Revenue = SUM(order_items.price), currency BRL (freight excluded).
-- Unless stated otherwise, only orders with order_status = 'delivered' are used.
USE olist;

-- ============================================================
-- 0. Data exploration and quality checks
-- ============================================================

-- 0a. Order status distribution.
-- Finding: 96,478 of 99,441 orders (97%) are delivered, so analysis uses delivered only.
SELECT order_status, COUNT(*) AS jumlah
FROM orders
GROUP BY order_status
ORDER BY jumlah DESC;

-- 0b. Date range of purchases.
-- Finding: 2016-09-04 to 2018-10-17. First and last months are incomplete.
SELECT MIN(order_purchase_timestamp) AS pesanan_pertama,
       MAX(order_purchase_timestamp) AS pesanan_terakhir
FROM orders;

-- 0c. Products without a category.
-- Finding: 610 of 32,951 products (1.85%). The JOIN to category_translation drops them.
SELECT COUNT(*) AS produk_tanpa_kategori
FROM products
WHERE product_category_name IS NULL;

-- ============================================================
-- 1. Monthly revenue trend
-- ============================================================
-- Finding: strong growth through 2017, peak in 2017-11 (7,289 orders, 987,765 BRL),
-- then a plateau of roughly 6,500-7,000 orders per month in 2018.
-- 2016 months and 2018-09/10 are excluded from the trend (too few delivered orders).
SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS bulan,
       COUNT(DISTINCT o.order_id) AS jumlah_pesanan,
       SUM(oi.price) AS pendapatan
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY bulan
ORDER BY bulan;

-- ============================================================
-- 2. Top 10 product categories by revenue
-- ============================================================
-- Finding: health_beauty leads (1.23M BRL), followed by watches_gifts and bed_bath_table.
-- Home categories (bed_bath_table, furniture_decor, housewares) appear three times in the top 10.
SELECT ct.product_category_name_english AS kategori,
       SUM(oi.price) AS pendapatan
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN category_translation ct ON p.product_category_name = ct.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY ct.product_category_name_english
ORDER BY pendapatan DESC
LIMIT 10;

-- ============================================================
-- 3. Does late delivery lower the review score?
-- ============================================================
-- Finding: late orders (about 8% of orders) average 2.57 stars vs 4.29 for on-time orders.
-- Limitation: some orders have more than one review and are counted once per review.
SELECT CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
            THEN 'Terlambat' ELSE 'Tepat waktu' END AS status_pengiriman,
       COUNT(DISTINCT o.order_id) AS jumlah_pesanan,
       ROUND(AVG(r.review_score), 2) AS rata_rata_rating
FROM orders o
JOIN reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY status_pengiriman
ORDER BY rata_rata_rating DESC;

-- ============================================================
-- 4. Repeat customers
-- ============================================================
-- customer_id is created per order, so people are identified by customer_unique_id.
-- Finding: 2,801 of 93,358 customers (3.00%) ordered more than once.
SELECT COUNT(*) AS total_pelanggan,
       SUM(CASE WHEN jumlah_order > 1 THEN 1 ELSE 0 END) AS pelanggan_berulang,
       ROUND(100 * SUM(CASE WHEN jumlah_order > 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS persen_berulang
FROM (
    SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS jumlah_order
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
) AS t;

-- ============================================================
-- 5. Delivery speed and late rate by state
-- ============================================================
-- Finding: remote northern states are slowest (RR, AP, AM, PA) but not always late.
-- AL has the highest late rate (23.9%); RJ has high volume (12,350 orders) with 13.5% late.
-- Small states (RR, AP, AC) have too few orders for firm conclusions.
SELECT c.customer_state AS negara_bagian,
       COUNT(DISTINCT o.order_id) AS jumlah_pesanan,
       ROUND(AVG(DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp)), 1) AS rata_rata_hari,
       ROUND(100 * SUM(CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1 ELSE 0 END) / COUNT(*), 2) AS persen_terlambat
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY rata_rata_hari DESC;

-- ============================================================
-- 6. (Optional) Payment methods
-- ============================================================
-- Finding: credit_card is 78.3% of payment value (12.5M BRL), boleto 17.9%, voucher 2.4%, debit_card 1.4%.
-- Covers all orders (no delivered filter). Order counts overlap because one order can use several methods.
SELECT p.payment_type AS jenis_pembayaran,
       COUNT(DISTINCT p.order_id) AS jumlah_pesanan,
       ROUND(SUM(p.payment_value), 2) AS total_pembayaran,
       ROUND(100 * SUM(p.payment_value) / (SELECT SUM(payment_value) FROM payments), 2) AS persen_nilai
FROM payments p
GROUP BY p.payment_type
ORDER BY total_pembayaran DESC;
