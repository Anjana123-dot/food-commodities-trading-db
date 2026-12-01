

-- Assignment SQL database design

-- Theme: Global Food Commodities Trading System

-- Branch name-SQL-assignment

-- Scenario

-- I want to help a food commodities trading desk decide where to buy grain and oilseed cargoes from, and where to sell them on to, while 
-- keeping an accurate running total of what is physical sitting in our warehouse. To do this I will store the commodities we trade (rice,wheat, sugar,corn,soybean,
-- palmoil, coffee, barley), the countries we deal with, and our current stock level per commodity. I will also store each country's monthly consumption pattern
-- (how much of a commodity a country typical needs per month), each producing country's exportable surplus per month,a price history table covering both 
-- the price we would pay to buy from a producer and the price we could sell for into a consuming market, and a C & F (Cost & Freight) table recording
-- the shipping cost to land a cargo at our hub from each origin. I will record every we make(BUY or SELL, quantity, agreed price, delivery status) in trades table.

-- Using export surplus, C & F cost and the latest buy price, I will write a query that sequences countries in the order we should buy from(cheapest landed
-- cost first). Using our own stock level, a country's monthly sonsumption and latest sell price, I will write a query that sequenecs countries in the order
-- we should sell to (best price first). I will use a stored procedure to move a trade from PENDING to DELIVERED, which automatically increases our stock
-- when a BUY is delivered and decreases when a SELL is delivered, refusing the operation if we don't hold enough stock to fulfill a sale.
-- I will use AUTO_INCREMENT for every primary key, ENUM for trade type/status, DECIMAL for moeny and quantifying fields, DATE for all dates, and I 
-- will enforce NOT NULL, UNIQUE and CHECK constraints where appropriate. I will normalise the data so that commodities, countries, stock, consumption,
-- surplus, prices, freight costs and trades each live in their own table with no duplicated data, linked by foreign keys. I will demonstrate a full
-- cycle: a BUY trade being delivered(stock goes up), a SELL trade being delivered(stock goes down), and a mistake trade being entered, cancelled and removed.


 
--- Section A: DESIGINING and CREATING the DATABASE

DROP DATABASE IF EXISTS food_commodities_trading;

CREATE DATABASE food_commodities_trading;

USE food_commodities_trading;


-- Table:Countries
-- Reference table for every country we trade with. 
-- Constrains:UNIQUE 
-- Data Type:CHAR
-- My own learning keep all tabspaces same otherwise get error. Also be careful with underscore not dash.

CREATE TABLE countries (
    country_id      INT AUTO_INCREMENT PRIMARY KEY,
    country_name    VARCHAR(50) NOT NULL UNIQUE,          
    region          VARCHAR(30) NOT NULL,
    currency_code   CHAR(3)     NOT NULL                  
);



-- Table: commodities
-- Reference table for every food commodity we trade.
-- Constrains:UNIQUE 
-- Data Type:DEFAULt

CREATE TABLE commodities (
    commodity_id			INT AUTO_INCREMENT PRIMARY KEY,
    commodity_name          VARCHAR(50) NOT NULL UNIQUE,  
    category                VARCHAR(30) NOT NULL,
    unit                    VARCHAR(10) NOT NULL DEFAULT 'MT',   
    standard_shelf_life_days INT NOT NULL
);



-- Table: stock
-- Our own current holding of each commodity (one row per commodity).
-- Data Type:DECIMAL and DATE
-- Constraints: CHECK


CREATE TABLE stock (
    stock_id            INT AUTO_INCREMENT PRIMARY KEY,
    commodity_id        INT NOT NULL UNIQUE,
    quantity_available  DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (quantity_available >= 0), 
    warehouse_location  VARCHAR(50) NOT NULL,
    last_updated        DATE NOT NULL DEFAULT (CURRENT_DATE),        
    FOREIGN KEY (commodity_id) REFERENCES commodities(commodity_id)
);



-- Table: monthly_consumption
-- How much of a commodity a country typically consumes in a given month.

CREATE TABLE monthly_consumption (
    consumption_id    INT AUTO_INCREMENT PRIMARY KEY,
    commodity_id      INT NOT NULL,
    country_id        INT NOT NULL,
    consumption_month DATE NOT NULL,
    consumption_qty   DECIMAL(12,2) NOT NULL CHECK (consumption_qty >= 0),
    FOREIGN KEY (commodity_id) REFERENCES commodities(commodity_id),
    FOREIGN KEY (country_id)   REFERENCES countries(country_id)
);
 


-- Table: export_surplus
-- How much of a commodity a producing country has available to export in a
-- given month.

CREATE TABLE export_surplus(
	surplus_id		INT AUTO_INCREMENT PRIMARY KEY,
	commodity_id	INT NOT NULL,
    country_id   	INT NOT NULL,
    surplus_month 	DATE NOT NULL,
    surplus_qty 	DECIMAL(12,2) NOT NULL CHECK (surplus_qty >= 0),
    FOREIGN KEY (commodity_id) REFERENCES commodities(commodity_id),
    FOREIGN KEY (country_id)   REFERENCES countries(country_id)
);

 

-- Table: price_history
-- Historic BUY prices (what we'd pay a producer) and SELL prices (what we can
-- charge a consuming market), per commodity, per country, per date.
-- Data Type: ENUM

CREATE TABLE price_history (
    price_id 		INT AUTO_INCREMENT PRIMARY KEY,
    commodity_id 	INT NOT NULL,
    country_id 		INT NOT NULL,
    price_date 		DATE NOT NULL,
    price_per_unit 	DECIMAL(10,2) NOT NULL CHECK (price_per_unit > 0),
    price_type 		ENUM('BUY','SELL') NOT NULL,         
    FOREIGN KEY (commodity_id) REFERENCES commodities(commodity_id),
    FOREIGN KEY (country_id)   REFERENCES countries(country_id)
);

-- Table: cf_costs
-- C&F (Cost & Freight) to land a cargo of a commodity at our hub from a
-- given origin country.

CREATE TABLE cf_costs (
    cf_cost_id        INT AUTO_INCREMENT PRIMARY KEY,
    commodity_id      INT NOT NULL,
    origin_country_id INT NOT NULL,
    cf_cost_per_unit  DECIMAL(10,2) NOT NULL CHECK (cf_cost_per_unit >= 0),
    effective_date    DATE NOT NULL,
    FOREIGN KEY (commodity_id)      REFERENCES commodities(commodity_id),
    FOREIGN KEY (origin_country_id) REFERENCES countries(country_id)
);



-- Table: trades
-- Every trade we agree, BUY or SELL, and its delivery status.

CREATE TABLE trades (
    trade_id              INT AUTO_INCREMENT PRIMARY KEY,
    commodity_id          INT NOT NULL,
    country_id            INT NOT NULL,
    trade_type            ENUM('BUY','SELL') NOT NULL,
    quantity              DECIMAL(12,2) NOT NULL CHECK (quantity > 0),
    agreed_price_per_unit DECIMAL(10,2) NOT NULL,
    trade_date            DATE NOT NULL,
    delivery_status       ENUM('PENDING','DELIVERED','CANCELLED') NOT NULL DEFAULT 'PENDING',
    delivery_date         DATE NULL,
    FOREIGN KEY (commodity_id) REFERENCES commodities(commodity_id),
    FOREIGN KEY (country_id)   REFERENCES countries(country_id)
);



-- SECTION B: POPULATING THE DATABASE (INSERT queries)

-- Insert into countries

INSERT INTO countries (country_name, region, currency_code) 
VALUES
    ('India',      'South Asia',     'INR'),
    ('USA',        'North America',  'USD'),
    ('Brazil',     'South America',  'BRL'),
    ('Vietnam',    'South East Asia','VND'),
    ('Thailand',   'South East Asia','THB'),
    ('Argentina',  'South America',  'ARS'),
    ('Ukraine',    'Europe',         'UAH'),
    ('Australia',  'Oceania',        'AUD');

-- Insert into commodities

INSERT INTO commodities (commodity_name, category, unit, standard_shelf_life_days) 
VALUES
    ('Rice',      'Grain',    'MT', 730),
    ('Wheat',     'Grain',    'MT', 545),
    ('Sugar',     'Sweetener','MT', 1095),
    ('Corn',      'Grain',    'MT', 365),
    ('Soybean',   'Oilseed',  'MT', 365),
    ('Palm Oil',  'Oil',      'MT', 180),
    ('Coffee',    'Beverage', 'MT', 730),
    ('Barley',    'Grain',    'MT', 545);

-- Insert into stock

INSERT INTO stock (commodity_id, quantity_available, warehouse_location)
VALUES
    (1, 15000, 'Mumbai Port'),
    (2, 22000, 'Rotterdam Hub'),
    (3, 9000,  'Santos Terminal'),
    (4, 18000, 'Houston Silo'),
    (5, 12000, 'Buenos Aires Depot'),
    (6, 7000,  'Klang Terminal'),
    (7, 4000,  'Santos Terminal'),
    (8, 6000,  'Odessa Port');

-- Insert into monthly_consumption
-- India-Rice, USA-Corn,USA-Soybean,Brazil-Sugar,Vietnam-Rice,Thailand-Rice,Ukraine-Wheat

INSERT INTO monthly_consumption (commodity_id, country_id, consumption_month, consumption_qty)
VALUES
    (1, 1, '2026-06-01', 5000),   
    (2, 1, '2026-06-01', 4000),   
    (4, 2, '2026-06-01', 9000),   
    (5, 2, '2026-06-01', 3000),   
    (3, 3, '2026-06-01', 2000),   
    (1, 4, '2026-06-01', 3000),   
    (1, 5, '2026-06-01', 2500),   
    (2, 7, '2026-06-01', 3500);   

-- Insert into export_surplus
-- India - Rice,Vietnam-Rice,Thailand-Rice,USA-Wheat,Ukraine-Wheat,Brazil-Soybean,Argentina-Soybean,Australia-Barley

INSERT INTO export_surplus (commodity_id, country_id, surplus_month, surplus_qty) 
VALUES
    (1, 1, '2026-06-01', 8000),   
    (1, 4, '2026-06-01', 6000),   
    (1, 5, '2026-06-01', 4000),   
    (2, 2, '2026-06-01', 7000),   
    (2, 7, '2026-06-01', 5000),   
    (5, 3, '2026-06-01', 9000),   
    (5, 6, '2026-06-01', 7000),   
    (8, 8, '2026-06-01', 3000);   

-- Insert into price_history
-- India Rice buy,Viethnam Rice buy,Thailand Rice buy,USA Wheat buy,Wkraine Wheat buy,Argentina Soybean buy,Australia Barley buy,
-- Sell Rice into India,Sell Corn into USA,Sell Soybean into USA,Sell Sugar into Brazil,Sell Rice into Vietnam,
-- Sell Rice into Thailand, Sell Wheat into Ukraine

INSERT INTO price_history (commodity_id, country_id, price_date, price_per_unit, price_type) 
VALUES
    (1, 1, '2026-07-01', 380, 'BUY'),   
    (1, 4, '2026-07-01', 365, 'BUY'),   
    (1, 5, '2026-07-01', 390, 'BUY'),  
    (2, 2, '2026-07-01', 310, 'BUY'),   
    (2, 7, '2026-07-01', 295, 'BUY'),   
    (5, 3, '2026-07-01', 420, 'BUY'),   
    (5, 6, '2026-07-01', 405, 'BUY'),   
    (8, 8, '2026-07-01', 260, 'BUY'),   
    (1, 1, '2026-07-05', 415, 'SELL'),  
    (4, 2, '2026-07-05', 300, 'SELL'),  
    (5, 2, '2026-07-05', 460, 'SELL'),
    (3, 3, '2026-07-05', 340, 'SELL'),  
    (1, 4, '2026-07-05', 400, 'SELL'),  
    (1, 5, '2026-07-05', 405, 'SELL'),  
    (2, 7, '2026-07-05', 330, 'SELL');  

-- Insert into cf_costs
-- Rice from India,RIce from Vietnam,Rice from Thailand,Wheat from USA, Wheat from Ukraine,
-- Soybean from Brazil,Soybean from Argentina, Barley from Australia

INSERT INTO cf_costs (commodity_id, origin_country_id, cf_cost_per_unit, effective_date) 
VALUES
    (1, 1, 45, '2026-07-01'),   
    (1, 4, 40, '2026-07-01'),   
    (1, 5, 50, '2026-07-01'),   
    (2, 2, 55, '2026-07-01'),   
    (2, 7, 48, '2026-07-01'),  
    (5, 3, 60, '2026-07-01'),   
    (5, 6, 58, '2026-07-01'),   
    (8, 8, 65, '2026-07-01');   

-- Insert into trades
-- last one is entered by mistake

INSERT INTO trades (commodity_id, country_id, trade_type, quantity, agreed_price_per_unit, trade_date,
delivery_status, delivery_date) VALUES
    (1, 4, 'BUY',  3000, 368, '2026-07-10', 'DELIVERED', '2026-07-18'),
    (2, 7, 'BUY',  4000, 300, '2026-07-12', 'DELIVERED', '2026-07-20'),
    (5, 6, 'BUY',  5000, 410, '2026-07-14', 'PENDING',   NULL),
    (1, 1, 'SELL', 2000, 415, '2026-07-15', 'DELIVERED', '2026-07-22'),
    (4, 2, 'SELL', 3000, 300, '2026-07-16', 'PENDING',   NULL),
    (3, 3, 'SELL', 1000, 340, '2026-07-16', 'DELIVERED', '2026-07-23'),
    (8, 8, 'BUY',  2000, 262, '2026-07-17', 'PENDING',   NULL),
    (5, 2, 'SELL', 1500, 460, '2026-07-18', 'DELIVERED', '2026-07-24'),
    (1, 1, 'BUY',  1000, 400, '2026-07-19', 'CANCELLED', NULL);   


-- SECTION C: STORED PROCEDURE
-- Confirms delivery of a PENDING trade and automatically adjusts stock:
-- BUY  delivered  -> stock increases
-- SELL delivered  -> stock decreases (refused if insufficient stock)

DELIMITER //

CREATE PROCEDURE sp_confirm_trade_delivery (IN p_trade_id INT)
BEGIN
	DECLARE v_commodity_id INT;
    DECLARE v_trade_type   VARCHAR(4);
    DECLARE v_quantity     DECIMAL(12,2);
    DECLARE v_status       VARCHAR(10);
    DECLARE v_current_stock DECIMAL(12,2);

    SELECT commodity_id, trade_type, quantity, delivery_status
      INTO v_commodity_id, v_trade_type, v_quantity, v_status
      FROM trades
      WHERE trade_id = p_trade_id;

    IF v_status <> 'PENDING' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Trade is not in PENDING status and cannot be delivered.';
    END IF;

    IF v_trade_type = 'BUY' THEN
        UPDATE stock
           SET quantity_available = quantity_available + v_quantity,
               last_updated = CURDATE()
           WHERE commodity_id = v_commodity_id;
    ELSE
        SELECT quantity_available INTO v_current_stock
          FROM stock WHERE commodity_id = v_commodity_id;

        IF v_current_stock < v_quantity THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Not enough stock available to fulfil this SELL trade.';
        END IF;

        UPDATE stock
           SET quantity_available = quantity_available - v_quantity,
               last_updated = CURDATE()
           WHERE commodity_id = v_commodity_id;
    END IF;

    UPDATE trades
       SET delivery_status = 'DELIVERED',
           delivery_date = CURDATE()
       WHERE trade_id = p_trade_id;
END //

DELIMITER ;



-- For Instructor's information-see below for your reference:
-- Keep in your(our) code all commands you(I have) used to set up your(our) database, tables, and all demo queries. 
-- You(I) can comment out queries you(I) do not want to be auto run

-- To run them remove the line at front and run the whole block to see out put.


-- Demo calls (commented out so the script doesn't auto-run them every time it
-- is executed-uncomment individually to test the procedure):

-- CALL sp_confirm_trade_delivery(3);  
--- Output: delivers the pending Soybean BUY, stock should rise 
-- CALL sp_confirm_trade_delivery(5);  
--- Output: -- delivers the pending Corn SELL, stock should fall 
-- CALL sp_confirm_trade_delivery(7);  
--- Output: -- delivers the pending Barley BUY, stock should rise 
-- CALL sp_confirm_trade_delivery(1);  
--- Output -- re-running on an already-DELIVERED trade raises an error


-- SECTION D: DEMONSTRATION / TEST QUERIES
-- (Kept in the file as required, commented out so running the whole script
-- only builds and seeds the database rather than printing everything.
-- Uncomment any block below to run it individually.)

-- D1.SUGGESTED BUY ORDER
-- For each commodity, rank countries with export surplus by landed cost
-- (latest BUY price + latest C&F cost), cheapest first.
-- Uses: JOIN, subqueries, ROUND(), ORDER BY

-- SELECT
--     x.commodity_name,
--     x.country_name,
--     x.surplus_qty,
--     x.buy_price,
--     x.cf_cost,
--     ROUND(x.buy_price + x.cf_cost, 2) AS landed_cost
-- FROM (
--     SELECT
--         c.commodity_name,
--         co.country_name,
--         es.surplus_qty,
--         (SELECT ph.price_per_unit FROM price_history ph
--            WHERE ph.commodity_id = es.commodity_id AND ph.country_id = es.country_id
--              AND ph.price_type = 'BUY'
--            ORDER BY ph.price_date DESC LIMIT 1) AS buy_price,
--         (SELECT cf.cf_cost_per_unit FROM cf_costs cf
--            WHERE cf.commodity_id = es.commodity_id AND cf.origin_country_id = es.country_id
--            ORDER BY cf.effective_date DESC LIMIT 1) AS cf_cost
--     FROM export_surplus es
--     JOIN commodities c ON c.commodity_id = es.commodity_id
--     JOIN countries co  ON co.country_id  = es.country_id
--     WHERE es.surplus_qty > 0
-- ) AS x
-- ORDER BY x.commodity_name, landed_cost ASC;



-- D2. SUGGESTED SELL ORDER
-- For each commodity we hold in stock, rank consuming countries by the
-- latest SELL price (best price first), only where we actually have stock.
-- Uses: JOIN, subqueries, CONCAT(), ORDER BY

-- SELECT
--     CONCAT(x.commodity_name, ' -> ', x.country_name) AS trade_lane,
--     x.consumption_qty,
--     x.sell_price,
--     x.our_stock
-- FROM (
--     SELECT
--         c.commodity_name,
--         co.country_name,
--         mc.consumption_qty,
--         s.quantity_available AS our_stock,
--         (SELECT ph.price_per_unit FROM price_history ph
--            WHERE ph.commodity_id = mc.commodity_id AND ph.country_id = mc.country_id
--              AND ph.price_type = 'SELL'
--            ORDER BY ph.price_date DESC LIMIT 1) AS sell_price
--     FROM monthly_consumption mc
--     JOIN commodities c ON c.commodity_id = mc.commodity_id
--     JOIN countries co  ON co.country_id  = mc.country_id
--     JOIN stock s       ON s.commodity_id = mc.commodity_id
--     WHERE s.quantity_available > 0
-- ) AS x
-- WHERE x.sell_price IS NOT NULL
-- ORDER BY x.commodity_name, x.sell_price DESC;



-- D3. AGGREGATE: TOTAL QUANTITY TRADED and NUMBER OF TRADES, PER COMMODITY
-- Uses: SUM, COUNT, JOIN, GROUP BY, ORDER BY

-- SELECT
--     c.commodity_name,
--     SUM(t.quantity)      AS total_traded_qty,
--     COUNT(*)             AS trade_count
-- FROM trades t
-- JOIN commodities c ON c.commodity_id = t.commodity_id
-- WHERE t.delivery_status <> 'CANCELLED'
-- GROUP BY c.commodity_name
-- ORDER BY total_traded_qty DESC;



-- D4. AGGREGATE:AVERAGE BUY PRICE PER COMMODITY, HIGHEST AVERAGE FIRST
-- Uses: AVG, JOIN, GROUP BY, ORDER BY, ROUND()

-- SELECT
--     c.commodity_name,
--     ROUND(AVG(ph.price_per_unit), 2) AS avg_buy_price
-- FROM price_history ph
-- JOIN commodities c ON c.commodity_id = ph.commodity_id
-- WHERE ph.price_type = 'BUY'
-- GROUP BY c.commodity_name
-- ORDER BY avg_buy_price DESC;



-- D5. CURRENT STOCK LEVELS WITH A HUMAN-REDABLE "as of" DATE
-- Uses: JOIN, DATE_FORMAT(), UPPER(), ORDER BY

-- SELECT
--     UPPER(c.commodity_name) AS commodity,
--     s.quantity_available,
--     s.warehouse_location,
--     DATE_FORMAT(s.last_updated, '%d %M %Y') AS stock_as_of
-- FROM stock s
-- JOIN commodities c ON c.commodity_id = s.commodity_id
-- ORDER BY s.quantity_available DESC;



-- D6. ALL PENDING TRADES AND HOW MANY DAYS THEY HAVE BEEN OUTSTANDING
-- Uses: JOIN, DATEDIFF(), ORDER BY

-- SELECT
--     tr.trade_id,
--     c.commodity_name,
--     co.country_name,
--     tr.trade_type,
--     tr.quantity,
--     DATEDIFF(CURDATE(), tr.trade_date) AS days_outstanding
-- FROM trades tr
-- JOIN commodities c ON c.commodity_id = tr.commodity_id
-- JOIN countries co  ON co.country_id  = tr.country_id
-- WHERE tr.delivery_status = 'PENDING'
-- ORDER BY days_outstanding DESC;



-- D7. EVERY DELIVERED TRADE, MOST RECENt FIRST
-- Uses: JOIN, ORDER BY

-- SELECT
--     tr.trade_id, c.commodity_name, co.country_name,
--     tr.trade_type, tr.quantity, tr.delivery_date
-- FROM trades tr
-- JOIN commodities c ON c.commodity_id = tr.commodity_id
-- JOIN countries co  ON co.country_id  = tr.country_id
-- WHERE tr.delivery_status = 'DELIVERED'
-- ORDER BY tr.delivery_date DESC;



-- D8. DELETE QUERY
-- Remove trades that were entered by mistake and cancelled.

-- DELETE FROM trades WHERE delivery_status = 'CANCELLED';



--- For my own Checks
 
USE food_commodities_trading;
SHOW TABLES;
SELECT COUNT(*) FROM trades;

--- Checking one block from section D.D1

SELECT
    x.commodity_name,
    x.country_name,
    x.surplus_qty,
    x.buy_price,
    x.cf_cost,
    ROUND(x.buy_price + x.cf_cost, 2) AS landed_cost
FROM (
    SELECT
        c.commodity_name,
        co.country_name,
        es.surplus_qty,
        (SELECT ph.price_per_unit FROM price_history ph
           WHERE ph.commodity_id = es.commodity_id AND ph.country_id = es.country_id
             AND ph.price_type = 'BUY'
           ORDER BY ph.price_date DESC LIMIT 1) AS buy_price,
        (SELECT cf.cf_cost_per_unit FROM cf_costs cf
           WHERE cf.commodity_id = es.commodity_id AND cf.origin_country_id = es.country_id
           ORDER BY cf.effective_date DESC LIMIT 1) AS cf_cost
    FROM export_surplus es
    JOIN commodities c ON c.commodity_id = es.commodity_id
    JOIN countries co  ON co.country_id  = es.country_id
    WHERE es.surplus_qty > 0
) AS x
ORDER BY x.commodity_name, landed_cost ASC;

--- Checking the stored procedure
--- Checking the stock level of Soybean before and after,also confirming a pending BUY delivery and checking the stock rise
-- before and after (should be +5000)


SELECT quantity_available FROM stock WHERE commodity_id = 5; 
CALL sp_confirm_trade_delivery(3);
SELECT quantity_available FROM stock WHERE commodity_id = 5; 

--- Worried but checking the delete query
--- Finally did not check the delete quesry, since it will DELETE permanantely and I will have to redo it again

-- SELECT COUNT(*) FROM trades;

-- DELETE FROM trades WHERE delivery_status = 'CANCELLED';













	
 
 
 