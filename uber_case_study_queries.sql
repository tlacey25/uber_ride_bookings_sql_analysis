# UBER CASE STUDY 

SELECT *
FROM uber_bookings_staging2;

# ----------------------------------------------------BASIC QUESTIONS--------------------------------------------------------------

# B.1) WHAT DATE RANGE DOES THE DATASET COVER?

SELECT MIN(`Date`), MAX(`Date`)
FROM uber_bookings_staging2;

-- The date range covers 1/1/24 to 12/30/24.


# B.2) WHICH MONTH GENERATED THE MOST REVENUE FOR UBER?

SELECT MONTHNAME(`DATE`) AS `Month`, SUM(`Booking Value`) AS `Total Value`
FROM uber_bookings_staging2
GROUP BY 1
ORDER BY 2 DESC;

-- March generated the most revenue for Uber, at 4,568,188 monetary units. 


# B.3) ANY OUTLIERS IN TERMS OF RIDE DISTANCE AND BOOKING VALUE? 

SELECT COUNT(`Booking Value`), COUNT(`Ride Distance`)
FROM uber_bookings_staging2;

WITH distance_cte AS
	(
    SELECT 
		`Ride Distance`,
		AVG(`Ride Distance`) OVER() AS avg_distance,
		STDDEV(`Ride Distance`) OVER() AS stdv_distance
	FROM uber_bookings_staging2
    )
SELECT `Ride Distance`, avg_distance, stdv_distance
FROM distance_cte
WHERE 
	ABS(`Ride Distance` - avg_distance) > 3 * stdv_distance;
    
-- The Ride Distance column did not return any records that lie outside of 3 standard deviations from the mean. The mean distance was 24.64 and the standard deviation was 14.

WITH value_cte AS
	(
    SELECT 
        `Booking Value`,
        AVG(`Booking Value`) OVER() AS avg_value,
		STDDEV(`Booking Value`) OVER() AS stdv_value
	FROM uber_bookings_staging2
    )
SELECT `Booking Value`, avg_value, stdv_value
FROM value_cte
WHERE 
    ABS(`Booking Value` - avg_value) > 3 * stdv_value;
    
-- There were 1444 records that returned outside of 3 standard deviations of the mean (which is only 1.42% of records within booking value). The mean value is 508.30 and the standard deviation is 395.80. 


# B.4) WHAT ARE THE MOST POPULAR PAYMENT METHODS?

SELECT `Payment Method`, COUNT(`Booking ID`)
FROM uber_bookings_staging2
WHERE `Payment Method` IS NOT NULL
GROUP BY 1
ORDER BY 2 DESC;

-- The most popular payment method is UPI. 


# --------------------------------------------------------INTERMEDIATE QUESTIONS---------------------------------------------------------------


# I.1) WHERE APPLICABLE, HOW DOES AVG VTAT AND AVG CTAT TREND AGAINST DRIVER RATING?

-- Utilized the correlation coefficient formula here to calculate any trends between AVG VTAT and AVG CTAT against Driver Ratings.

SELECT
	(COUNT(*) * SUM(`AVG VTAT` * `Driver Ratings`) - SUM(`AVG VTAT`) * SUM(`Driver Ratings`)) 
    / SQRT(
		(COUNT(*) * SUM(`AVG VTAT` * `AVG VTAT`) - POW(SUM(`AVG VTAT`), 2)) *
		(COUNT(*) * SUM(`Driver Ratings` * `Driver Ratings`) - POW(SUM(`Driver Ratings`), 2))
	) AS vtat_trend
FROM uber_bookings_staging2
WHERE `AVG VTAT` IS NOT NULL AND `Driver Ratings` IS NOT NULL;

-- For average pickup time, the correlation coefficient calculates to -0.0054, indicating that there is little negative to no correlation to Driver Ratings.

SELECT
	(COUNT(*) * SUM(`AVG CTAT` * `Driver Ratings`) - SUM(`AVG CTAT`) * SUM(`Driver Ratings`)) 
    / SQRT(
		(COUNT(*) * SUM(`AVG CTAT` * `AVG CTAT`) - POW(SUM(`AVG CTAT`), 2)) *
		(COUNT(*) * SUM(`Driver Ratings` * `Driver Ratings`) - POW(SUM(`Driver Ratings`), 2))
	) AS ctat_trend
FROM uber_bookings_staging2
WHERE `AVG CTAT` IS NOT NULL AND `Driver Ratings` IS NOT NULL;

-- The correlation coefficient for trip duration against driver ratings calculates to 0.00081, proving little positive trend to no trend at all. 


# I.2) WHICH TYPE OF VEHICLES ON AVERAGE HAVE THE HIGHEST BOOKING VALUE?

SELECT (`Vehicle Type`), ROUND(AVG(`Booking Value`),2) AS avg_bv
FROM uber_bookings_staging2
GROUP BY `Vehicle Type`
ORDER BY 2 DESC;

-- The Go Sedans had the highest average booking value at 511.50, followed by Bikes at an average book value at 510.20, and finally, Premier Sedans at an average book value of 509.57. 
-- All vehicles have an average within 10 monetary units. 


# I.3) IDENTIFY THE KEY AREAS FOR IMPROVEMENT TO REDUCE CUSTOMER CANCELLATIONS. 

WITH cancellations_cte AS
	(
	SELECT `Reason for cancelling by Customer`, COUNT(`Reason for cancelling by Customer`) AS count_reasons
	FROM uber_bookings_staging2
	WHERE `Booking Status` = 'Cancelled by Customer'
	GROUP BY `Reason for cancelling by Customer`
    )
SELECT *, ROUND(((count_reasons/SUM(count_reasons) OVER()))*100,2) AS pct_cancellations
FROM cancellations_cte
ORDER BY 3 DESC;

-- 'Wrong Address' takes the lead with 22.5% of cancellations, followed by 'Change of plans' at 22.41%, 'Driver is not moving towards pickup location' at 22.24%, 'Drivers asked to cancel' at 21.86%, and 'AC is not working' at 11%. 
-- The AC not working shouldn't be a reason for cancellations. In other words, every Uber driver should have a fully functional vehicle before taking rides for improved customer experience, especially during extreme temperatures. 
-- More information on why drivers were asking to cancel would have been more helpful to give an educated analysis there.
-- There should be a check-in during the pick-up period to either provide assurance to the customer and to keep them up to date. Leaving it up to the driver to take responsibility in messaging the customer themselves can lead to mistakes, lack of communication, etc. 
-- An incorrect address seems to be a very fixable issue. I think it would help if the driver not only confirms the name of the customer at pickup, but the address of the destination, as well. 


# I.4) IS THERE ANY CORRELATION BETWEEN CUSTOMER SATISFACTION AND THE BOOKING VALUE OF A RIDE?

SELECT
	(COUNT(*) * SUM(`Booking Value` * `Customer Rating`) - SUM(`Booking Value`) * SUM(`Customer Rating`)) 
    / SQRT(
		(COUNT(*) * SUM(`Booking Value` * `Booking Value`) - POW(SUM(`Booking Value`), 2)) *
		(COUNT(*) * SUM(`Customer Rating` * `Customer Rating`) - POW(SUM(`Customer Rating`), 2))
	) AS csat_trend
FROM uber_bookings_staging2
WHERE `Booking Value` IS NOT NULL AND `Customer Rating` IS NOT NULL;

-- Used correlation coefficient calculation here, as well, which returned a coefficient of -0.00029, proving little to no correlation at all. 


# ---------------------------------------------------------ADVANCED QUESTIONS------------------------------------------------------------------



# A.1) IDENTIFY PEAK BOOKING HOURS BY DAY OF WEEK AND THE RATE OF WHICH NO DRIVERS CAN BE FOUND.

# Peak Booking Hours
#-------------------------------------------------------------------------------------

WITH peak_bookings_cte AS 
	(
    SELECT 
        DAYNAME(`Date`) AS day_of_week,
        HOUR(`Time`) AS hour_of_day,
        COUNT(`Booking ID`) AS bookings
    FROM uber_bookings_staging2
    GROUP BY DAYNAME(`Date`), HOUR(`Time`)
	),
ranked_bookings_cte AS 
	(
    SELECT *,
	ROW_NUMBER() OVER(PARTITION BY day_of_week ORDER BY bookings DESC) AS ranking
    FROM peak_bookings_cte
	)
SELECT 
    day_of_week,
    hour_of_day,
    bookings
FROM ranked_bookings_cte
WHERE ranking = 1
ORDER BY bookings DESC;

-- The 18th hour of each day during the week had the most bookings, with Monday's having the most bookings out of all days. 
    
# 'No Driver Found' Rate
#---------------------------------------------------------------------------------------

SELECT
	SUM(CASE WHEN `Booking Status` = 'No Driver Found' THEN 1 ELSE 0 END) * 100 / COUNT(`Booking Status`) AS `No Driver Found Rate`
FROM uber_bookings_staging2;

SELECT COUNT(`Booking Status`)
FROM uber_bookings_staging2
WHERE `Booking Status` = 'No Driver Found';

-- Out of all 150,000 bookings, only 10,500 of them had a 'No Driver Found' status, which calculates to 7% of all bookings.


# A.2) IDENTIFY V.I.P CUSTOMERS WHO HAVE A HIGH FREQUENCY OF BOOKINGS AND VALUE.

SELECT `Customer ID`, num_bookings AS `Total Bookings`, sum_bv AS `Total Booking Value`
FROM 
	(
    SELECT 
		`Customer ID`, 
		COUNT(`Booking ID`) AS num_bookings, 
		ROUND(AVG(COUNT(`Booking ID`)) OVER(),2) AS avg_bookings,
        SUM(`Booking Value`) AS sum_bv,
		ROUND(AVG(SUM(`Booking Value`)) OVER(),2) AS avg_bv
    FROM uber_bookings_staging2
    WHERE `Booking Value` IS NOT NULL AND `Booking ID` IS NOT NULL AND `Booking Status` = 'Completed'
    GROUP BY `Customer ID`
    ) AS no_nulls
WHERE num_bookings > avg_bookings AND sum_bv > avg_bv 
ORDER BY 2 DESC, 3 DESC;

-- There are 361 customers who had above average bookings and above average booking value. The average number of bookings is 1 booking and the average total value is 510.67

#A.3) IDENTIFY POTENTIAL AREAS IN WHICH AN INCREASE IN FLEET SIZE CAN GENERATE MORE REVENUE.

SELECT `Pickup Location`,
	SUM(`Booking Status` = 'No Driver Found') AS count_ndf,
    COUNT(*) AS total_bookings,
    ROUND(AVG(`Booking Status` = 'No Driver Found') * 100, 2) AS pct_ndf
FROM uber_bookings_staging2
GROUP BY `Pickup Location`
HAVING pct_ndf > 8
ORDER BY 2 DESC
;

-- This query returns 18 locations that have more than 8% of bookings with a status of 'No Driver Found' (which is 1% greater than the overall rate for the entire dataset (7%)). 
-- These are the areas that need the most attention to increase fleet size and meet demand.  


