-- Create database named ecommerce
CREATE DATABASE ecommerce;

--  Use the database named ecommerce
USE ecommerce

-- Create a new table online_ecommerce inside the database ecommerce 
CREATE TABLE online_ecommerce(Order_Number decimal,
State_Code varchar(5),
Customer_Name varchar(25),
Order_Date date,
Order_Status varchar(15),
Product varchar(25),
Category varchar(25),
Brand varchar(20),
Cost decimal,
Sales decimal,
Quantity decimal,
Total_Cost decimal,
Total_Sales decimal,
Assigned_Supervisor varchar(25) 
);

-- load data into the table online_ecommerce from the csv file "Online-eCommerce.csv"
LOAD DATA LOCAL INFILE 'D:/DataScience/Case Study/Elevate labs/Task4/Online-eCommerce.csv'
INTO TABLE online_ecommerce
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(
    Order_Number,
    State_Code,
    Customer_Name,
    @raw_order_date,
    Order_Status,
    Product,
    Category,
    Brand,
    Cost,
    Sales,
    Quantity,
    Total_Cost,
    Total_Sales,
    Assigned_Supervisor
)
SET Order_Date = STR_TO_DATE(@raw_order_date, '%d/%m/%Y');

-- Permits loading data from local files
SET GLOBAL local_infile = 1;

-- Show all the content from the table
SELECT * FROM online_ecommerce;

-- Shows all delivered items 
SELECT Order_Number,Customer_Name,Order_Date,Sales
FROM online_ecommerce
WHERE Order_Status="Delivered";

--  Shows all delivered Samsung orders with total sales of at least 10,000
SELECT Order_Number,Customer_Name,Order_Date,Total_Sales
FROM online_ecommerce
WHERE Order_Status="Delivered" AND Brand="Samsung" AND Total_Sales>=10000;

-- top 5 customers according to sales
SELECT Customer_Name,Brand,Category,SUM(Total_Sales) as All_Time_Sales
FROM  online_ecommerce
GROUP BY Customer_Name,Brand,Category
ORDER BY All_Time_Sales DESC
LIMIT 5;

-- Top 2 customers (by total sales) for each brand
WITH RankedSales AS (
    SELECT 
        Customer_Name,
        Brand,
        Category,
        SUM(Total_Sales) AS All_Time_Sales,
        ROW_NUMBER() OVER (PARTITION BY Brand ORDER BY SUM(Total_Sales) DESC) AS rn
    FROM online_ecommerce
    WHERE Customer_Name IS NOT NULL 
      AND TRIM(Customer_Name) <> ''
      AND Brand IS NOT NULL
      AND TRIM(Brand) <> ''
    GROUP BY Customer_Name, Brand, Category
)
SELECT 
    Customer_Name,
    Brand,
    Category,
    All_Time_Sales
FROM RankedSales
WHERE rn <= 2
ORDER BY Brand, All_Time_Sales DESC;

-- Brandwise yearly sales
SELECT 
    Brand,
    DATE_FORMAT(Order_Date, '%Y') AS Year,
    SUM(Total_Sales) AS Yearly_Brand_Sales
FROM online_ecommerce
WHERE Brand IS NOT NULL AND TRIM(Brand) <> ''
GROUP BY Brand, DATE_FORMAT(Order_Date, '%Y')
ORDER BY Brand, Year;


-- Best-selling product in each category. 
WITH RankedProducts AS (
    SELECT 
        Category,
        Product,
        SUM(Total_Sales) AS Total_Category_Sales,
        ROW_NUMBER() OVER (PARTITION BY Category ORDER BY SUM(Total_Sales) DESC) AS rn
    FROM online_ecommerce
    WHERE Category IS NOT NULL 
      AND Category <> '' 
      AND Product IS NOT NULL 
      AND Product <> ''
    GROUP BY Category, Product
)
SELECT Category, Product, Total_Category_Sales
FROM RankedProducts
WHERE rn = 1;

-- Category contribution to total sales
SELECT 
    Category,
    SUM(Total_Sales) AS Category_Sales,
    ROUND(SUM(Total_Sales) * 100 / (SELECT SUM(Total_Sales) FROM online_ecommerce), 2) AS Percentage_Contribution
FROM online_ecommerce
GROUP BY Category
ORDER BY Category_Sales DESC;

-- Customers who purchased the same type of product (category & brand) in the same state, but from different orders.
SELECT 
    a.Order_Number AS Order1_Number,
    a.Customer_Name AS Order1_Customer,
    b.Order_Number AS Order2_Number,
    b.Customer_Name AS Order2_Customer,
    a.State_Code,
    a.Category,
    a.Brand,
    ROUND( (AVG(a.Total_Sales) + AVG(b.Total_Sales)) / 2, 2 ) AS Avg_Total_Sales
FROM online_ecommerce a
INNER JOIN online_ecommerce b
    ON a.State_Code = b.State_Code
    AND a.Category = b.Category
    AND a.Brand = b.Brand
    AND a.Order_Number <> b.Order_Number
GROUP BY 
    a.Order_Number, a.Customer_Name,
    b.Order_Number, b.Customer_Name,
    a.State_Code, a.Category, a.Brand
ORDER BY a.State_Code, a.Category, a.Brand;

-- Average total sales per state code
SELECT State_Code,AVG(Total_Sales) as AVG_Total_Sales
FROM online_ecommerce
GROUP BY State_Code
HAVING AVG_Total_Sales>0
