# UBER CASE STUDY DATA CLEANING

# CREATING STAGING TABLE

SELECT *
FROM uber_bookings
;

CREATE TABLE uber_bookings_staging
LIKE uber_bookings;

SELECT *
FROM uber_bookings_staging
;

INSERT INTO uber_bookings_staging
SELECT *
FROM uber_bookings;

# REMOVING DUPICATES

SELECT *
FROM uber_bookings_staging
;

SELECT *,
ROW_NUMBER() OVER(PARTITION BY `Date`, `Time`, `Booking ID`, `Booking Status`, `Customer ID`, `Vehicle Type`, 
`Pickup Location`, `Drop Location`, `Avg VTAT`, `Avg CTAT`, `Cancelled Rides by Customer`, `Reason for cancelling by Customer`, 
`Cancelled Rides by Driver`, `Driver Cancellation Reason`, `Incomplete Rides`, `Incomplete Rides Reason`, `Booking Value`, `Ride Distance`, 
`Driver Ratings`, `Customer Rating`, `Payment Method`) AS row_num
FROM uber_bookings_staging
WHERE row_num > 1
;

WITH duplicate_cte AS
	(
    SELECT *,
	ROW_NUMBER() OVER(PARTITION BY `Date`, `Time`, `Booking ID`, `Booking Status`, `Customer ID`, `Vehicle Type`, 
	`Pickup Location`, `Drop Location`, `Avg VTAT`, `Avg CTAT`, `Cancelled Rides by Customer`, `Reason for cancelling by Customer`, 
	`Cancelled Rides by Driver`, `Driver Cancellation Reason`, `Incomplete Rides`, `Incomplete Rides Reason`, `Booking Value`, `Ride Distance`, 
	`Driver Ratings`, `Customer Rating`, `Payment Method`) AS row_num
	FROM uber_bookings_staging
    )
SELECT *
FROM duplicate_cte
WHERE row_num > 1;

-- No duplicate rows returned with the CTE. 
-- Need to change data type of certain rows, like Date, Time, Booking Value, AVG VTAT, AVG CTAT, Driver Rating, Customer Rating, and Ride Distance.
-- Also need to remove quotes from Customer ID and Booking ID

CREATE TABLE uber_bookings_staging2 (
  `Date` text,
  `Time` text,
  `Booking ID` text,
  `Booking Status` text,
  `Customer ID` text,
  `Vehicle Type` text,
  `Pickup Location` text,
  `Drop Location` text,
  `Avg VTAT` text,
  `Avg CTAT` text,
  `Cancelled Rides by Customer` text,
  `Reason for cancelling by Customer` text,
  `Cancelled Rides by Driver` text,
  `Driver Cancellation Reason` text,
  `Incomplete Rides` text,
  `Incomplete Rides Reason` text,
  `Booking Value` text,
  `Ride Distance` text,
  `Driver Ratings` text,
  `Customer Rating` text,
  `Payment Method` text,
  `Row_Num` INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO uber_bookings_staging2
SELECT *,
	ROW_NUMBER() OVER(PARTITION BY `Date`, `Time`, `Booking ID`, `Booking Status`, `Customer ID`, `Vehicle Type`, 
	`Pickup Location`, `Drop Location`, `Avg VTAT`, `Avg CTAT`, `Cancelled Rides by Customer`, `Reason for cancelling by Customer`, 
	`Cancelled Rides by Driver`, `Driver Cancellation Reason`, `Incomplete Rides`, `Incomplete Rides Reason`, `Booking Value`, `Ride Distance`, 
	`Driver Ratings`, `Customer Rating`, `Payment Method`) AS row_num
	FROM uber_bookings_staging;

# STANDARDIZING THE DATA

SELECT *
FROM uber_bookings_staging2;

-- Altering Booking ID and Customer ID records to remove the quotations. 

UPDATE uber_bookings_staging2
SET `Booking ID` = SUBSTRING(`Booking ID`,2,10),
	`Customer ID` = SUBSTRING(`Customer ID`,2,10);

-- Updating the data types for a Date, Time, Booking Value, AVG VTAT, AVG CTAT, Driver Rating, Customer Rating, and Ride Distance. 

SELECT `Date`, str_to_date(`Date`, '%m/%d/%Y'),
		`Time`, str_to_date(`Time`, '%H:%i:%s %p')
FROM uber_bookings_staging2;

UPDATE uber_bookings_staging2
SET `Date` = str_to_date(`Date`, '%m/%d/%Y'),
		`Time` = str_to_date(`Time`, '%H:%i:%s %p');

ALTER TABLE uber_bookings_staging2
MODIFY COLUMN `Date` DATE;

ALTER TABLE uber_bookings_staging2
MODIFY COLUMN `Time` TIME;

ALTER TABLE uber_bookings_staging2
MODIFY `AVG VTAT` DEC(10,1);

ALTER TABLE uber_bookings_staging2
MODIFY `AVG CTAT` DEC(10,1);

ALTER TABLE uber_bookings_staging2
MODIFY `Driver Ratings` DEC(10,1);

ALTER TABLE uber_bookings_staging2
MODIFY `Customer Rating` DEC(10,1);

ALTER TABLE uber_bookings_staging2
MODIFY `Booking Value` INT;

ALTER TABLE uber_bookings_staging2
MODIFY `Ride Distance` DEC(10,2);

-- Next queries are just checking to make sure the data types alone were changed without truncating the values. 

SELECT *
FROM uber_bookings
ORDER BY `Date`, `Time`;

SELECT *
FROM uber_bookings_staging2
ORDER BY `Date`, `Time`;

# LOOKING AT NULLS AND BLANKS

-- no nulls or blanks to remove 

# REMOVE UNECESSARY COLUMNS OR ROWS

SELECT COUNT(`Booking Status`), COUNT(`Cancelled Rides by Customer`)
FROM uber_bookings_staging2
WHERE `Booking Status` = 'Cancelled by Customer'
;

SELECT COUNT(`Booking Status`), COUNT(`Cancelled Rides by Driver`)
FROM uber_bookings_staging2
WHERE `Booking Status` = 'Cancelled by Driver'
;

SELECT COUNT(`Booking Status`), COUNT(`Incomplete Rides`)
FROM uber_bookings_staging2
WHERE `Booking Status` = 'Incomplete'
;

-- Some of the columns seemed to be redundant with the Booking Status column. I am deleting the columns that are only taking up space below:

ALTER TABLE uber_bookings_staging2
DROP COLUMN `Cancelled Rides by Customer`;

ALTER TABLE uber_bookings_staging2
DROP COLUMN `Cancelled Rides by Driver`;

ALTER TABLE uber_bookings_staging2
DROP COLUMN `Incomplete Rides`;

ALTER TABLE uber_bookings_staging2
DROP COLUMN Row_Num;

-- Final, cleaned table. 

SELECT *
FROM uber_bookings_staging2
;



