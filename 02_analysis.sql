-- Retail sales in 2025. Prices and costs are in rupees.
USE RetailSalesPortfolio;
GO

SET NOCOUNT ON;
IF DB_NAME() <> N'RetailSalesPortfolio'
    THROW 50000, 'Select the RetailSalesPortfolio database first.', 1;

-- What was in order 3?
-- The customer bought two power banks at Rs 1,044 each. The list price was Rs 1,099.
SELECT i.OrderID, p.ProductName, i.Quantity, i.UnitSalePrice,
       i.Quantity * i.UnitSalePrice AS LineTotal
FROM dbo.OrderItems AS i
JOIN dbo.Products AS p ON p.ProductID = i.ProductID
WHERE i.OrderID = 3
ORDER BY i.ProductID;

-- How much did customers spend per order?
-- Order 3 appears twice after the join. Count its ID once when working out the average.
SELECT SUM(i.Quantity * i.UnitSalePrice) AS TotalRevenue,
       COUNT(DISTINCT o.OrderID) AS TotalOrders,
       COUNT(DISTINCT o.CustomerID) AS ActiveCustomers,
       CAST(SUM(i.Quantity * i.UnitSalePrice) /
            NULLIF(COUNT(DISTINCT o.OrderID), 0) AS DECIMAL(14,2)) AS AverageOrderValue
FROM dbo.Orders AS o
JOIN dbo.OrderItems AS i ON i.OrderID = o.OrderID;

-- Which category made the most gross profit?
-- Use the cost recorded at the time of sale. A product's cost can change later.
WITH CategorySales AS (
    SELECT p.Category,
           SUM(i.Quantity * i.UnitSalePrice) AS Revenue,
           SUM(i.Quantity * (i.UnitSalePrice - i.UnitCost)) AS GrossProfit
    FROM dbo.Products AS p
    JOIN dbo.OrderItems AS i ON i.ProductID = p.ProductID
    GROUP BY p.Category
)
SELECT Category, Revenue, GrossProfit,
       CAST(100.0 * GrossProfit / NULLIF(Revenue, 0) AS DECIMAL(6,1)) AS MarginPct
FROM CategorySales
ORDER BY GrossProfit DESC, Category;

-- Which five products brought in the most revenue?
SELECT TOP (5) p.ProductName, SUM(i.Quantity) AS UnitsSold,
       SUM(i.Quantity * i.UnitSalePrice) AS Revenue
FROM dbo.Products AS p
JOIN dbo.OrderItems AS i ON i.ProductID = p.ProductID
GROUP BY p.ProductID, p.ProductName
ORDER BY Revenue DESC, p.ProductID;

-- Do those same products come first when ranked by gross profit?
WITH ProductSales AS (
    SELECT p.ProductID, p.ProductName,
           SUM(i.Quantity * i.UnitSalePrice) AS Revenue,
           SUM(i.Quantity * (i.UnitSalePrice - i.UnitCost)) AS GrossProfit
    FROM dbo.Products AS p
    JOIN dbo.OrderItems AS i ON i.ProductID = p.ProductID
    GROUP BY p.ProductID, p.ProductName
)
SELECT ProductID, ProductName, Revenue,
       DENSE_RANK() OVER (ORDER BY Revenue DESC) AS RevenueRank,
       GrossProfit,
       DENSE_RANK() OVER (ORDER BY GrossProfit DESC) AS ProfitRank
FROM ProductSales
ORDER BY RevenueRank, ProductID;

-- How much did the shop sell each month?
SELECT CONVERT(char(7), o.OrderDate, 120) AS SalesMonth,
       SUM(i.Quantity * i.UnitSalePrice) AS Revenue
FROM dbo.Orders AS o
JOIN dbo.OrderItems AS i ON i.OrderID = o.OrderID
GROUP BY CONVERT(char(7), o.OrderDate, 120)
ORDER BY SalesMonth;

-- In which months did sales fall?
-- All 12 months have sales. January has no earlier month in this sample.
WITH MonthlySales AS (
    SELECT CONVERT(char(7), o.OrderDate, 120) AS SalesMonth,
           SUM(i.Quantity * i.UnitSalePrice) AS Revenue
    FROM dbo.Orders AS o
    JOIN dbo.OrderItems AS i ON i.OrderID = o.OrderID
    GROUP BY CONVERT(char(7), o.OrderDate, 120)
),
Comparison AS (
    SELECT SalesMonth, Revenue,
           LAG(Revenue) OVER (ORDER BY SalesMonth) AS PreviousRevenue
    FROM MonthlySales
)
SELECT SalesMonth, Revenue, PreviousRevenue,
       CAST(100.0 * (Revenue - PreviousRevenue) /
            NULLIF(PreviousRevenue, 0) AS DECIMAL(10,2)) AS GrowthPercent
FROM Comparison
ORDER BY SalesMonth;

-- Where did customers place the most orders, and how much did they spend?
SELECT c.City, COUNT(DISTINCT o.OrderID) AS Orders,
       SUM(i.Quantity * i.UnitSalePrice) AS Revenue
FROM dbo.Customers AS c
JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
JOIN dbo.OrderItems AS i ON i.OrderID = o.OrderID
GROUP BY c.City
ORDER BY Revenue DESC, c.City;

-- Who ordered more than once?
-- Orders already has one row per purchase, so COUNT(*) works here.
SELECT c.CustomerID, c.CustomerName, COUNT(*) AS OrderCount
FROM dbo.Customers AS c
JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
GROUP BY c.CustomerID, c.CustomerName
HAVING COUNT(*) > 1
ORDER BY OrderCount DESC, c.CustomerID;

-- Who spent the most over the year?
SELECT TOP (5) c.CustomerID, c.CustomerName,
       SUM(i.Quantity * i.UnitSalePrice) AS Spending
FROM dbo.Customers AS c
JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
JOIN dbo.OrderItems AS i ON i.OrderID = o.OrderID
GROUP BY c.CustomerID, c.CustomerName
ORDER BY Spending DESC, c.CustomerID;

-- Group customers by annual spend. The cutoffs here are Rs 2,000 and Rs 5,000.
WITH CustomerTotals AS (
    SELECT o.CustomerID, SUM(i.Quantity * i.UnitSalePrice) AS Spending
    FROM dbo.Orders AS o
    JOIN dbo.OrderItems AS i ON i.OrderID = o.OrderID
    GROUP BY o.CustomerID
),
Bands AS (
    SELECT Spending,
           CASE WHEN Spending >= 5000 THEN 'High'
                WHEN Spending >= 2000 THEN 'Medium'
                ELSE 'Low' END AS SpendingBand
    FROM CustomerTotals
)
SELECT SpendingBand, COUNT(*) AS Customers, SUM(Spending) AS Revenue
FROM Bands
GROUP BY SpendingBand
ORDER BY Revenue DESC, SpendingBand;

-- Are any records missing or invalid? All four counts should be zero.
SELECT
    (SELECT COUNT(*) FROM dbo.Orders AS o
     LEFT JOIN dbo.Customers AS c ON c.CustomerID = o.CustomerID
     WHERE c.CustomerID IS NULL) AS OrphanOrders,
    (SELECT COUNT(*) FROM dbo.OrderItems AS i
     LEFT JOIN dbo.Orders AS o ON o.OrderID = i.OrderID
     LEFT JOIN dbo.Products AS p ON p.ProductID = i.ProductID
     WHERE o.OrderID IS NULL OR p.ProductID IS NULL) AS OrphanItems,
    (SELECT COUNT(*) FROM dbo.Orders AS o
     LEFT JOIN dbo.OrderItems AS i ON i.OrderID = o.OrderID
     WHERE i.OrderID IS NULL) AS EmptyOrders,
    (SELECT COUNT(*) FROM dbo.OrderItems
     WHERE Quantity <= 0 OR UnitSalePrice < 0 OR UnitCost < 0) AS InvalidItems;
