# theLook Sales Analytics: dbt Star Schema and Metabase Dashboard

An end-to-end analytics engineering project. It turns raw e-commerce data in Google BigQuery into a tested star schema with dbt, then into a Metabase dashboard that sales, finance, and operations teams could use.

![theLook Sales Overview dashboard](images/dashboard.png)

## The question

A business team needs answers to everyday questions: How is revenue trending? Which customers come back? Which marketing channels bring in money? Where do shoppers drop off? How fast do orders arrive, and what gets returned? Raw tables cannot answer these directly, because the same numbers would be calculated differently in every report. This project builds one clean, tested set of tables so every chart uses the same definitions.

## The data

The source is [theLook eCommerce](https://console.cloud.google.com/marketplace/product/bigquery-public-data/thelook-ecommerce), a free public dataset in BigQuery (`bigquery-public-data.thelook_ecommerce`) for a fictional online clothing store. It is computer-generated, which matters for the findings below. I used five tables:

| Table | What it holds |
| --- | --- |
| `users` | One row per customer account, with location and how they found the store |
| `orders` | One row per order, with status and shipping and delivery times |
| `order_items` | One row per item sold, with its price and status |
| `products` | One row per product, with category, brand, cost, and list price |
| `events` | One row per action on the website, such as viewing a product or adding to cart |

## How it works

### 1. Staging layer (dbt views)

Five `stg_` models clean the raw tables. They rename unclear columns (for example, `id` becomes `customer_id` or `product_id`), keep only the columns needed, and give every table the same naming style. They are built as views, which are saved queries that take no storage.

### 2. Star schema (dbt tables)

The mart layer follows dimensional modeling. Fact tables hold events to count and add up, and dimension tables describe them.

| Model | Type | One row per | What it adds |
| --- | --- | --- | --- |
| `fct_order_items` | Fact | Item sold | Revenue, cost, gross profit, and whether the sale was lost to a cancellation or return |
| `fct_orders` | Fact | Order | Full and kept revenue, days to ship, days in transit, days to deliver |
| `fct_sessions` | Fact | Website visit | Product views, cart adds, and whether the visit ended in a purchase |
| `dim_customers` | Dimension | Customer | Lifetime orders and revenue, and a Repeat, One-time, or No purchases segment |
| `dim_products` | Dimension | Product | Category, brand, cost, list price, and margin per unit |
| `dim_date` | Dimension | Calendar day | Year, quarter, month, and weekday, for grouping any fact by time |

![dbt lineage graph](images/lineage_graph.png)

### 3. Data quality tests

Every model has dbt tests that run with `dbt test`, and all of them pass:

- **Unique and not null** on every table's ID, so no row is duplicated or missing its key.
- **Accepted values** on order and item status, so only the five known statuses can appear.
- **Relationships** from the fact tables to the dimensions, so every sale and order points to a customer, product, and calendar day that exist.

### 4. Dashboard (Metabase)

The `theLook Sales Overview` dashboard in Metabase reads only from the star schema. Every chart is written in SQL, and the queries are saved in `dashboard_queries/`.

| Row | Chart | Query |
| --- | --- | --- |
| Revenue | Monthly revenue and orders | `01_monthly_revenue_and_orders.sql` |
| Revenue | Average order value by month | `02_average_order_value.sql` |
| Customers | Customers by segment | `03_customers_by_segment.sql` |
| Customers | Revenue by acquisition channel | `04_revenue_by_acquisition_channel.sql` |
| Website | Shopping funnel | `05_shopping_funnel.sql` |
| Website | Conversion rate by traffic source | `06_conversion_rate_by_traffic_source.sql` |
| Operations | Shipping and delivery time by month | `07_shipping_and_delivery_time.sql` |
| Operations | Top 8 categories by return rate | `08_top_8_categories_by_return_rate.sql` |

## Findings

**Revenue has grown quickly while order size has stayed steady.** Monthly kept revenue rose from a few thousand dollars in 2019 to more than $400,000 a month by late 2026, and order counts rose with it. Average order value held at roughly $75 to $80 the whole time. So the growth came from more orders, not bigger ones.

**Most customers buy only once.** About 46,000 customers bought once, about 20,000 bought more than once, and about 34,000 signed up without ever buying. Turning one-time buyers into repeat buyers, and getting sign-ups to a first purchase, are the two clearest opportunities.

**Search brings in far more revenue than any other channel.** Customers who found the store through search account for more than four times the revenue of the next channel, Organic. Facebook, Email, and Display each bring in much less.

**The funnel loses most shoppers at the cart.** Of 681,018 website visits, 63% added something to the cart and 27% ended in a purchase.

**Orders move quickly and consistently.** Orders ship in about 1.5 days on average and arrive about 4 days after they are placed, and both times have barely changed since 2020.

**Returns are high and similar across categories.** In the categories with the highest return rates, such as suits and sport coats, swimwear, and pants, roughly 30% of delivered items were sent back, and the top categories differ by only a point or two.

**Some patterns show the data is synthetic.** Every visit includes a product view, the purchase rate is almost exactly 27% for every traffic source, which is much higher than real online stores usually see, and return rates barely differ between product categories. In real data I would expect large differences between channels. I kept these charts because noticing when numbers look too clean is part of checking data before trusting it.

## How to run it

### Build the models

Requires Python 3 and a Google Cloud project with BigQuery. The free BigQuery sandbox works; tables it creates expire after 60 days, and `dbt run` rebuilds them.

```bash
brew install --cask google-cloud-sdk
gcloud auth application-default login
git clone https://github.com/vlopezss/thelook-dbt.git
cd thelook-dbt
python3 -m venv venv
source venv/bin/activate
pip install "dbt-core>=1.10,<2" "dbt-bigquery>=1.10,<2"
```

Open `profiles.yml` and change `project` to your own Google Cloud project ID. Then:

```bash
dbt debug
dbt run
dbt test
dbt docs generate
dbt docs serve
```

`dbt run` creates a `thelook_analytics` dataset in your project holding all 11 models. `dbt docs serve` opens a documentation site with every model, column, and test, plus the lineage graph.

### Build the dashboard

1. Install Java (`brew install --cask temurin`), download Metabase with `curl -L -o metabase.jar https://downloads.metabase.com/latest/metabase.jar`, and start it with `java -jar metabase.jar`. Open http://localhost:3000.
2. In Google Cloud, create a service account with the BigQuery Data Viewer, BigQuery Metadata Viewer, and BigQuery Job User roles, and download a JSON key. Keep the key out of this repository.
3. In Metabase, add a BigQuery database using your project ID and the key, limited to the `thelook_analytics` dataset.
4. Create a SQL question from each file in `dashboard_queries/` and add them to one dashboard.

## Files

| Path | What it holds |
| --- | --- |
| `models/staging/` | Five staging models, the source definitions, and their tests |
| `models/marts/` | The star schema: three fact tables, three dimension tables, and their tests |
| `dashboard_queries/` | The SQL behind each dashboard chart |
| `images/` | The lineage graph and dashboard screenshots |
| `dbt_project.yml` | Project settings: staging builds as views, marts as tables |
| `profiles.yml` | BigQuery connection settings |

## Built with

SQL, dbt, Google BigQuery, Metabase, Python
