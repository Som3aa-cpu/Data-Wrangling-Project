# Online Retail Consumer Behavior Analysis System (Olist E-Commerce)

## Overview
End-to-end data wrangling, SQL transformation, customer segmentation, and Tableau visualization pipeline analyzing Brazilian e-commerce consumer behavior.

## Dataset Citation
- **Source:** Brazilian E-Commerce Public Dataset by Olist (Kaggle: `olistbr/brazilian-ecommerce`)
- **Core Tables Used:** `orders`, `order_items`, `customers`, `products`, `product_category_name_translation`, `order_payments`, `order_reviews`

## Pipeline Architecture
1. **Ingestion & Wrangling (`notebooks/01_data_ingestion_and_cleaning`):** Missing value handling, datetime parsing, outlier filtering, and deduplication using `pandas` and `numpy`.
2. **Relational Modeling & SQL (`sql/`):** Multi-table joins, CTEs, and window functions in Databricks SQL to compute RFM metrics, purchase frequency, and cohort retention.
3. **Behavioral Modeling (`notebooks/03_eda_clustering_and_market_basket`):** K-Means customer segmentation and Market Basket product affinity analysis using `scikit-learn`.
4. **Visualization (`tableau/`):** Interactive Tableau dashboards covering executive KPIs, customer personas, and cross-sell product affinity.
