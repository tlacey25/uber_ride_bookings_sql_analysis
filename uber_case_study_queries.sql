# UBER CASE STUDY PORTFOLIO PROJECT

SELECT *
FROM uber_bookings_staging2;

# What date range does the dataset cover?

SELECT MIN(`Date`), MAX(`Date`)
FROM uber_bookings_staging2;

-- The date range spans from 1/1/24 to 12/30/24. 12/31/2024 is the only date that is left out of this data.

# Which month generated the most revenue for Uber?

SELECT MONTHNAME(`Date`) AS `Month`, SUM(`Booking Value`) AS `Sum Value`
FROM uber_bookings_staging2
WHERE `Booking Status` IN ('Completed','Incomplete')
GROUP BY MONTHNAME(`Date`)
ORDER BY 2 DESC;

-- March generated the most revenue for Uber at 4,568,188.
-- Completed and incomplete rides had book value, whereas the cancelled rides did not. 

# Any outliers in terms of ride distance or booking value?

-- Using the Z-Score rule for this question. 

-- Ride Distance Outliers

WITH rd_stats AS 
	(
    SELECT AVG(`Ride Distance`) AS mean, STDDEV(`Ride Distance`) AS std
    FROM uber_bookings_staging2
	)
SELECT *,
    (`Ride Distance` - mean) / NULLIF(std, 0) AS z_score
FROM uber_bookings_staging2 u 
CROSS JOIN rd_stats r
WHERE ABS((u.`Ride Distance` - r.mean) / NULLIF(r.std, 0)) > 3;

-- Using z-score logic, there was no data from the Ride Distance column returned that was three standard deviations away from the mean. In other words, there were no outliers here. 

-- Booking Value Outliers

WITH bv_stats AS 
	(
    SELECT ROUND(AVG(`Booking Value`),2) AS mean, ROUND(STDDEV(`Booking Value`),2) AS stdv
    FROM uber_bookings_staging2
    WHERE `Booking Status` IN('Completed','Incomplete')
	)
SELECT `Booking Value`, stdv, mean,
    ROUND((`Booking Value` - mean) / NULLIF(stdv, 0),2) AS z_score,
    COUNT(*) OVER() AS returned_rows
FROM uber_bookings_staging2 u 
CROSS JOIN bv_stats b
WHERE ABS((u.`Booking Value` - b.mean) / NULLIF(b.stdv, 0)) > 3;

-- In this query, there were 1444 rows that returned outside of three standard deviations from the mean. In terms of booking value, these returned rows are our outliers. This would be less than 1% (exactly 0.96%) of our data, so there is not much impact from these values.

# What are the most popular payment methods?

SELECT `Payment Method`, COUNT(`Payment Method`) AS count_pmts
FROM uber_bookings_staging2
GROUP BY `Payment Method`
ORDER BY 2 DESC;

-- UPI was the most popular payment method with 45909 counts, followed by Cash at 25367 counts, then Uber Wallet at 12276.

# Where applicable, how does Avg VTAT and Avg CTAT trend against driver rating?

SELECT `AVG VTAT`, `AVG CTAT`, `Driver Ratings`,
ROUND(AVG(`AVG VTAT`) OVER(),2), ROUND(AVG(`AVG CTAT`) OVER(),2)
FROM uber_bookings_staging2
WHERE `AVG VTAT` IS NOT NULL AND `AVG CTAT` IS NOT NULL
ORDER BY 3 DESC;

SELECT `Driver Ratings`, ROUND(AVG(`AVG VTAT`),2) AS total_avg_vtat, ROUND(AVG(`AVG CTAT`),2) AS total_avg_ctat
FROM uber_bookings_staging2
WHERE `AVG VTAT` IS NOT NULL AND `AVG CTAT` IS NOT NULL AND `Driver Ratings` IS NOT NULL
GROUP BY `Driver Ratings`
ORDER BY 1 DESC;

-- There does seem to be a correlation between driver ratings, avg vtat, and avg ctat. There is a trend of shorter pick up times having higher ratings, and when that is paired with shortest times  from pickup destination, it further supports that argument. It does seem that the pick up time is the sole driver in comparison to the trip duration. 

# Which type of vehicles on average have the highest booking value?

SELECT (`Vehicle Type`), AVG(`Booking Value`) AS avg_bv, COUNT(`Vehicle Type`) AS count_vehicles, AVG(`Booking Value`)/AVG(`Ride Distance`) AS avg_value_per_km
FROM uber_bookings_staging2
GROUP BY `Vehicle Type`
ORDER BY 2 DESC;

-- The Go Sedans had the highest average booking value at 511.50, followed by Bikes at an average book value at 510.20, and finally, Premier Sedans at an average book value of 509.57. 
-- All vehicles have an average within 10 monetary units. 
-- Go Sedans also had the highest average booking value per kilometer travelled, at 20.78 per km. 

# Identify the key areas for improvement to reduce customer cancellations.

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

# Is there any correlation between customer satisfaction and the booking value and distance of a ride?

SELECT  `Customer Rating`, AVG(`Booking Value`) AS avg_value, AVG(`Ride Distance`) AS avg_distance
FROM uber_bookings_staging2
WHERE `Customer Rating` IS NOT NULL
GROUP BY `Customer Rating`
ORDER BY `Customer Rating` DESC;

-- There doesn't seem to be a correlation between customer satisfaction, book value, or distance. There are a handful of rides that were shorter and cheaper with good ratings and vice versa for bad ratings. I don't believe timeliness and distance tells the entire picture. In our earlier statement, I stand by the argument that pickup time is a big controlling factor in driver ratings. 

# Identify peak booking hours by day of week and the rate of which no drivers can be found.

-- Peak Booking Hours by Day

WITH peak_bookings_cte AS
	(
	SELECT DAYNAME(`Date`) AS day_of_week,
    HOUR(`Time`) AS hour_of_day,
    COUNT(`Booking ID`) AS bookings,
    ROUND(AVG(`Booking Status` = 'No Driver Found') * 100,2) AS pct_unfound
	FROM uber_bookings_staging2
	GROUP BY DAYNAME(`Date`), HOUR(`Time`)
		)
SELECT *
FROM peak_bookings_cte
-- WHERE pct_unfound > 8.5 (remove the comment to run query with WHERE statement. 
ORDER BY CASE day_of_week
	WHEN 'Sunday' THEN 1
	WHEN 'Monday' THEN 2
	WHEN 'Tuesday' THEN 3
	WHEN 'Wednesday' THEN 4
	WHEN 'Thursday' THEN 5
	WHEN 'Friday' THEN 6
	WHEN 'Saturday' THEN 7
	END, pct_unfound DESC;

-- On Sundays, 18:00 had the most bookings at 1756 counts. 
-- On Mondays, 18:00 had the most bookings at 1835 counts. 
-- On Tuesdays, 18:00 had the most bookings at 1763 counts. 
-- On Wednesday, 18:00 had the most bookings at 1789 counts. 
-- On Thursdays, 18:00 had the most bookings at 1687 counts. 
-- On Fridays, 18:00 had the most bookings of at 1767 counts. 
-- On Saturdays, 18:00 had the most bookings of at 1800 counts. 

-- 18:00 seems to be the busiest time of the day everyday of the week when it comes to uber bookings, with Monday being the highest of all. 
-- The rate of 'No Drivers Found' are highest on Wednesdays at 2:00, with 10.77% of bookings being unfound (195 bookings for that day and hour).

# Identify VIP customers who have a high frequency of bookings and value.

SELECT *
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
WHERE num_bookings > avg_bookings AND sum_bv > avg_bv AND num_bookings > 2
ORDER BY 2 DESC, 4 DESC;

-- I am basing my criteria of VIP members as customers who have above average booking value and above average booking counts with completed rides.
-- The average booking value was 510.67 and the average bookings were 1.00. 
-- There were only three customers with three completed rides. CID7828101 at 4722 booking value, CID8727691 at 1519 booking value, and CID4523979 at 947 booking value. 

# Identify potential areas in which an increase in fleet size can generate more revenue.

SELECT *
FROM
	(
	SELECT *,
	ROUND(AVG(count_pickups) OVER (),0) AS avg_pickups,
	ROUND(AVG(sum_bv) OVER (),0) AS avg_value
	FROM 
		(
		SELECT `Pickup Location`, COUNT(`Pickup Location`) AS count_pickups, SUM(`Booking Value`) AS sum_bv
		FROM uber_bookings_staging2
		GROUP BY `Pickup Location`
		) AS potential_opportunities
	) AS potential_opportunities2
WHERE count_pickups > avg_pickups AND sum_bv < avg_value
ORDER BY 2,3
LIMIT 10
;

-- I based my criteria on which areas needed the most attention to increase revenues around the average number of pickups (852) and the average booking value (294,581). 
-- The query above returned 22 locations that fell above both average pickups and below average booking value. Of those returned locations, the bottom 10 were Moti Nagar, Patel Chowk, Indirapuram, Sikanderpur, Sonipat, Adarsh Nagar, Anand Vihar, Pulbangash, Chadni Chowk, and Rohini East. These cities are in ascending order from least amount of pickups above the average that fell below average revenue. 

