# Uber Ride Bookings Analysis (MySQL)

This project answers a ride-sharing data analysis case study using MySQL. The dataset covers Uber bookings in the Delhi NCR region for 2024, with insights into booking patterns, vehicle performance, revenue streams, cancellation behavior, and customer satisfaction. The questions are grouped into basic, intermediate, and advanced levels, and the queries use CTEs, window functions, and z-score outlier detection to surface findings and recommendations.

## Dataset

- **Source:** [uber_bookings.csv](https://github.com/tlacey25/uber_ride_bookings_sql_analysis/blob/76aa0a04a9c4b930e973e21f65b4d43fc0d0c12d/uber_bookings.csv)
- **Coverage:** 1/1/2024 to 12/30/2024 (12/31/2024 is the only date missing)
- **Table used:** `uber_bookings_staging2`, the cleaned staging table
- **Key fields:** Date, Time, Booking ID, Booking Status, Customer ID, Vehicle Type, Pickup Location, Payment Method, Booking Value, Ride Distance (km), Avg VTAT, Avg CTAT, Driver Ratings, Customer Rating (1-5 scale), and Reason for cancelling by Customer
- **Note:** Booking value is shown in the dataset's native currency (not specified in the source).

**Glossary:** *VTAT* is the average time (in minutes) for the driver to reach the pickup location. *CTAT* is the average trip duration (in minutes) from pickup to destination.

## Tools and Techniques

- MySQL
- CTEs and subqueries
- Window functions 
- Aggregates nested in window functions 
- Z-score
- Conditional aggregation and grouping

## How to Use

All queries are in [uber_case_study_queries.sql](https://github.com/tlacey25/uber_ride_bookings_sql_analysis/blob/76aa0a04a9c4b930e973e21f65b4d43fc0d0c12d/uber_case_study_queries.sql), in the same order as the questions below, with my findings written as comments under each query. To run them, load the dataset into MySQL as a table named `uber_bookings_staging2` and run the queries in order. The charts in this README were built from the results reported in those comments.

## Key Findings at a Glance

| Level | Question | Finding |
|---|---|---|
| Basic | Date range | 1/1/2024 to 12/30/2024 |
| Basic | Top month by booking value | March, at 4,568,188 |
| Basic | Outliers | None in ride distance; 1,444 booking value outliers (0.96% of data) |
| Basic | Top payment method | UPI (45,909), then Cash (25,367), then Uber Wallet (12,276) |
| Intermediate | Wait times vs. driver rating | Shorter pickup times appear to correlate with higher driver ratings |
| Intermediate | Highest average booking value by vehicle | Go Sedan (511.50, and 20.78 per km); all vehicles within 10 units |
| Intermediate | Customer cancellation reasons | Four reasons sit near 22% each; 'AC not working' was the lowest, accounting for 11%  of cancellations.|
| Intermediate | Customer satisfaction vs. value and distance | No visible correlation |
| Advanced | Peak booking hour | 18:00 every day, highest on Mondays (1,835 bookings) |
| Advanced | Highest "No Driver Found" rate | Wednesday at 02:00 (10.77% of 195 bookings) |
| Advanced | VIP customers | 3 customers with 3 completed rides and above-average booking value |
| Advanced | Fleet opportunities | 22 pickup locations with above-average pickups but below-average booking value |

---

## Basic

### 1. What date range does the dataset cover?

Bookings run from 1/1/2024 to 12/30/2024. 12/31/2024 is the only date left out.

### 2. Which month generated the most revenue?

March had the highest booking value at **4,568,188**. Only completed and incomplete rides carry a booking value (cancelled rides have none), so the query filters to those two statuses.

### 3. Are there outliers in ride distance or booking value?

I used the z-score rule (more than 3 standard deviations from the mean) with a CTE that computes the mean and standard deviation, then cross joins it back to the table.

- **Ride distance:** no rows were more than 3 standard deviations from the mean, so there are no outliers.
- **Booking value:** 1,444 rows fell outside 3 standard deviations, reported as 0.96% of the data. The impact on overall results is small.

### 4. What are the most popular payment methods?

UPI was the most popular payment method with **45,909** bookings, followed by Cash (25,367) and Uber Wallet (12,276).

---

## Intermediate

### 1. How do average VTAT and CTAT trend against driver rating?

I averaged VTAT and CTAT for each driver rating. Shorter pickup times appear to go with higher ratings, and shorter trip times point the same way, which supports the pattern. Pickup time looks like the stronger factor of the two.

### 2. Which vehicle types have the highest average booking value?

Go Sedan led at **511.50**, followed by Bike at 510.20 and Premier Sedan at 509.57. All vehicle types average within 10 monetary units of each other, so average booking value is nearly identical across vehicles. Go Sedan also had the highest booking value per kilometer, at **20.78 per km**.

### 3. What are the key areas for improvement to reduce customer cancellations?

Share of customer-cancelled bookings by reason:

| Reason | % of cancellations |
|---|---|
| Wrong address | 22.50% |
| Change of plans | 22.41% |
| Driver is not moving towards pickup location | 22.24% |
| Driver asked to cancel | 21.86% |
| AC is not working | 11.00% |

The two driver-related reasons (driver not moving toward pickup and driver asked to cancel) together account for about **44%** of customer cancellations, the largest group.

**Recommendations**

- **AC not working:** Require frequent vehicle servicing for Uber drivers, starting at a quarterly basis, to ensure a positive customer experience.
- **Driver not moving toward pickup:** Add an automated check-in during the pickup window so the customer is reassured and kept up to date.
- **Wrong address:** Have the driver confirm the customer's name **and** the destination address at pickup.
- **Driver asked to cancel:** Incorporate collecting data on the reasons drivers are asking to cancel rides for better understanding and minimization of those occurrences. 

### 4. Is customer satisfaction correlated with booking value and ride distance?

There is no visible correlation. Comparing average booking value and ride distance across customer ratings showed no clear pattern. Value and distance don't explain satisfaction; pickup time seems to be a better candidate.

---

## Advanced

### 1. What are the peak booking hours by day of week, and when is "No Driver Found" most common?

**Peak hours.** 18:00 is the busiest hour every day of the week, and Monday is the highest of all:

| Day | Bookings at 18:00 |
|---|---|
| Sunday | 1,756 |
| Monday | 1,835 |
| Tuesday | 1,763 |
| Wednesday | 1,789 |
| Thursday | 1,687 |
| Friday | 1,767 |
| Saturday | 1,800 |

**No Driver Found.** The highest rate is on Wednesdays at 02:00, where 10.77% of bookings found no driver. That hour has only 195 bookings across the year (about 21 with no driver), so it is a small sample compared with the roughly 1,800 bookings at the 18:00 peak.

### 2. Who are the VIP customers?

Customers book rarely: the average customer has **1.00** completed bookings with an average total booking value of **510.67**. I defined a VIP as a customer with above-average value, above-average bookings, and more than 2 completed rides. Three customers qualify:

| Customer ID | Completed bookings | Total booking value |
|---|---|---|
| CID7828101 | 3 | 4,722 |
| CID8727691 | 3 | 1,519 |
| CID4523979 | 3 | 947 |

### 3. Where could a larger fleet generate more revenue?

I compared each pickup location against the average number of pickups (852) and the average total booking value (294,581). **22 locations** had above-average pickups but below-average booking value. Pickup counts include every booking attempt, while booking value only exists for rides that happened, so these look like high-demand areas where demand is not converting into rides.

Ranked by fewest pickups above average, the list of 10 starts with Moti Nagar, Patel Chowk, Indirapuram, Sikanderpur, Sonipat, Adarsh Nagar, Anand Vihar, Pulbangash, Chadni Chowk, and Rohini East.

---

## Limitations and Next Steps

- **Booking value is gross, not Uber revenue.** Totals use the quoted booking value and do not account for Uber's expenses.
- **Repeat customers are rare** (about 1 completed booking per customer), so the VIP analysis rests on a very small group.
- **Several results are very flat** (similar peak counts every day, near-identical vehicle averages), which can happen with synthetic data.

## Repository Contents

```
uber-case-study/
├── README.md
├── uber_bookings.csv
├── uber_case_study_queries.sql        # all queries with commentary
└── uber_case_study_cleaning.sql/      # cleaning processes with commentary  
```

## Author

Tyrus Lacey Jr | (https://www.linkedin.com/in/tyruslaceyjr/)
