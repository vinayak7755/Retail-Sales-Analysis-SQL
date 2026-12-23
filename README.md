# Retail sales in SQL Server

**Did the category with the highest sales also earn the most gross profit?**

Electronics led sales in this sample of 1,250 orders. Clothing sales were ₹1,47,832 lower, yet clothing earned the shop ₹16,168 more in gross profit.

The difference comes down to the cost of the products. For every ₹100 in sales, the shop kept about ₹49 on clothing and ₹37 on electronics after paying for the goods.

| Category | Sales | Gross profit | Gross margin |
| --- | ---: | ---: | ---: |
| Electronics | ₹7,50,392 | ₹2,80,472 | 37.4% |
| Clothing | ₹6,02,560 | ₹2,96,640 | 49.2% |
| Home & Living | ₹5,66,417 | ₹2,66,712 | 47.1% |
| Grocery | ₹2,14,495 | ₹52,555 | 24.5% |

Together, the four categories earned ₹8,96,379 in gross profit on ₹21,33,864 in sales.

The same pattern shows up in the [product rankings](results/05_product_rank.csv). Headphones came first in sales and fourth in gross profit. Jeans came second in sales and first in gross profit.

## One order, two rows, three items

Order 3 is a useful way to check the maths. The customer bought a wall clock for ₹649 and two power banks for ₹1,044 each. The bill came to **₹2,737**.

| Product | Quantity | Price paid per unit | Line total |
| --- | ---: | ---: | ---: |
| Power bank | 2 | ₹1,044 | ₹2,088 |
| Wall clock | 1 | ₹649 | ₹649 |

There are two ways to get this order wrong. Using the catalogue price of ₹1,099 for each power bank would add ₹110 to the bill. Counting both rows as separate orders would bring down the average order value.

Here's a quick check for the whole year.

```sql
SELECT COUNT(*) AS ProductLines,
       COUNT(DISTINCT OrderID) AS Orders
FROM dbo.OrderItems;
```

The query gives 2,195 product lines and 1,250 orders. Dividing the year's sales of ₹21,33,864 by 1,250 gives **₹1,707.09 per order**.

## Run it in SSMS

1. Open [01_setup.sql](01_setup.sql) in SQL Server Management Studio. Run the whole file with **F5**. It creates the `RetailSalesPortfolio` database and loads the sample records. If you've already loaded this dataset, skip this step.
2. Open [02_analysis.sql](02_analysis.sql) and press **F5**. The first result shows order 3. The next two show the yearly totals and the category comparison.
3. Compare each result with the numbered CSV files in [results](results/). The last query checks for missing or invalid records. All four counts should be zero.

The [data](data/) folder has the same records as the setup script. No CSV import is needed. The setup requires permission to create a database on the first run and leaves existing tables alone.

## About the data

This is a SQL practice project with fictional sales from January to December 2025. The sample covers 850 customers across eight Indian cities. Each order belongs to one customer, and each row in `OrderItems` records one product on that order.

Gross profit uses the sale price and unit cost recorded on each order line. The sample excludes returns, delivery charges, taxes and overheads. The margin is gross profit divided by sales.

[Read the one-page report](Retail_Sales_2025.pdf)
