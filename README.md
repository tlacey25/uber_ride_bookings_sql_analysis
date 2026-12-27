# Uber Ride Bookings Analysis (MySQL)

This project answers a ride-sharing data analysis case study using MySQL. The dataset covers Uber bookings in the Delhi NCR region for 2024, with insights into booking patterns, vehicle performance, revenue streams, cancellation behavior, and customer satisfaction. The questions are grouped into basic, intermediate, and advanced levels, and the queries use CTEs, window functions, and z-score outlier detection to surface findings and recommendations.

## Dataset

- **Source:** [uber_bookings.csv](https://github.com/tlacey25/uber_ride_bookings_sql_analysis/blob/76aa0a04a9c4b930e973e21f65b4d43fc0d0c12d/uber_bookings.csv)
- **Coverage:** 1/1/2024 to 12/30/2024 (12/31/2024 is the only date missing)
- **Table used:** `uber_bookings_staging2`, the cleaned staging table
- **Key fields:** Date, Time, Booking ID, Booking Status, Customer ID, Vehicle Type, Pickup Location, Payment Method, Booking Value, Ride Distance (km), Avg VTAT, Avg CTAT, Driver Ratings, Customer Rating (1-5 scale), and Reason for cancelling by Customer
- **Note:** Booking value is shown in the dataset's native currency (not specified in the source).

**Glossary:** *VTAT* is the average time (in minutes) for the driver to reach the pickup location. *CTAT* is the average trip duration (in minutes) from pickup to destination.

## Instructions for Use

All queries are in [uber_case_study_queries.sql](https://github.com/tlacey25/uber_ride_bookings_sql_analysis/blob/76aa0a04a9c4b930e973e21f65b4d43fc0d0c12d/uber_case_study_queries.sql), in the same order as the questions below, with my findings written as comments under each query. To run them, load the dataset into MySQL as a table named `uber_bookings_staging2` and run the queries in order.

## Key Findings at a Glance

| Level | Question | Finding |
|---|---|---|
| Basic | Date range | 1/1/2024 to 12/30/2024 |
| Basic | Top month by booking value | March, at 4,568,188 |
| Basic | Outliers | None in ride distance; 1,444 booking value outliers (1.42% of dataset) |
| Basic | Top payment method | UPI, followed by Cash, then Uber Wallet. |
| Intermediate | Wait times vs. driver rating | Very little to no visible trend. |
| Intermediate | Highest average booking value by vehicle | Go Sedans, with the remaining vehicles falling within 10 units. |
| Intermediate | Customer cancellation reasons | Four reasons sit near 22% each; 'AC not working' was the lowest, accounting for 11%  of cancellations.|
| Intermediate | Customer satisfaction vs. value and distance | No visible correlation |
| Advanced | Peak booking hour | 18:00 every day, highest on Mondays (at 1,835 bookings) |
| Advanced | "No Driver Found" rate | 7% of the dataset returned a 'No Driver Found' booking status. |
| Advanced | VIP customers | 361 customers with above-average bookings and above-average booking value. |
| Advanced | Fleet opportunities | 18 pickup locations with bookings that have above-average 'No Driver Found' rates. |

---

## Basic

### 1. What date range does the dataset cover?

Bookings run from 1/1/2024 to 12/30/2024. 12/31/2024 is the only date left out.

### 2. Which month generated the most revenue?

March had the highest booking value at **4,568,188**. Only completed and incomplete rides carry a booking value (cancelled rides have none), so the query filters to those two statuses.

<img width="840" height="450" alt="Monthly Revenue" src="https://github.com/user-attachments/assets/e3dc75d7-8b33-4e98-a20d-0d21038cdb66" />

### 3. Are there outliers in ride distance or booking value?

I used the z-score rule (more than 3 standard deviations from the mean) with a CTE that computes the mean and standard deviation, then cross joins it back to the table.

- **Ride distance:** no rows were more than 3 standard deviations from the mean, so there are no outliers.
- **Booking value:** 1,444 rows fell outside 3 standard deviations, reported as 1.42% of the data. The impact on overall results is small.

### 4. What are the most popular payment methods?

UPI was the most popular payment method with **45,909** bookings, followed by Cash (25,367 bookings) and Uber Wallet (12,276 bookings).

<img width="370" height="450" alt="Popular Payment Methods" src="https://github.com/user-attachments/assets/c86196fe-3d2b-4de4-a05d-3a0f19e353db" />

---

## Intermediate

### 1. How do average VTAT and CTAT trend against driver rating?

For average pickup time (Avg VTAT), the correlation coefficient calculates to -0.0054, indicating that there is little negative to no correlation to Driver Ratings. The correlation coefficient for trip duration (Avg CTAT)  against driver ratings calculates to 0.00081, showing little positive to no correlation at all. 

### 2. Which vehicle types have the highest average booking value?

Go Sedans led at **511.50**, followed by Bike at 510.20 and Premier Sedan at 509.57. All vehicle types average within 10 monetary units of each other, so average booking value is nearly identical across vehicles.

<img width="325" height="450" alt="Booking Value by Vehicle" src="https://github.com/user-attachments/assets/94374293-9c34-4cbc-818b-7ebe8a79c390" />

### 3. What are the key areas for improvement to reduce customer cancellations?

Share of customer-cancelled bookings by reason:

| Reason | % of cancellations |
|---|---|
| Wrong address | 22.50% |
| Change of plans | 22.41% |
| Driver is not moving towards pickup location | 22.24% |
| Driver asked to cancel | 21.86% |
| AC is not working | 11.00% |

The two driver-related reasons (driver not moving toward pickup and driver asked to cancel) together account for about **44%** of customer cancellations, the largest group. More data on why the drivers are cancelling would bring more understanding and context as to how that can be improved.

Wrong address and dysfunctional AC units in vehicles are the most controllable reasons for cancellations. Change of plans seem to be the only reason that is uncontrollable.

### 4. Is customer satisfaction correlated with booking value and ride distance?

There is no visible correlation. Comparing average booking value and ride distance across customer ratings showed no clear pattern.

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

**No Driver Found.** Out of all 150,000 bookings, only 10,500 of them had a 'No Driver Found' status, which calculates to 7% of all bookings.

### 2. Who are the VIP customers?

Customers book rarely: the average customer has **1.00** completed bookings with an average total booking value of **510.67**. There are 361 customers who had above average bookings and above average booking value together.

### 3. Where could a larger fleet generate more revenue?

I compared each pickup location against the "No Driver Found' rate (7%). **18 locations** had more than 8% of bookings with a status of 'No Driver Found'. These are the areas that need the most attention to increase fleet size and meet demand. 

---

## Final Remarks

**Recommendations for Customer Cancellations**

- **AC not working:** Consider offering vehicle servicing as a perk for Uber drivers to ensure a positive customer experience and consistent maintenance. 
- **Driver not moving toward pickup:** Add an automated check-in during the pickup window so the customer is reassured and kept up to date.
- **Wrong address:** Have the driver confirm the customer's name **and** the destination address at pickup before the ride is allowed to proceed.
- **Driver asked to cancel:** Incorporate collecting data on the reasons drivers are asking to cancel rides for better understanding and minimization of those occurrences. 

**Recommendations for Fleet Opportunities**

- **Consider a promotion or incentive to join in areas of unmet demand** Incentivizing becoming an Uber driver in low-participation areas could spark interest in the community. 
- **Offer higher payouts to drivers who may be willing to make a further drive** If the supply of drivers cannot be increased, apply more focus on incentivizing current drivers to make a further trip.
- **Several results are very flat** (similar peak counts every day, near-identical vehicle averages), which can happen with synthetic data.

## Interactive Dashboard

[View the interactive dashboard on Tableau Public](https://public.tableau.com/app/profile/tyrus.lacey/viz/UberCaseStudyDashboard/UberBookingsDashboard)

<img width="1352" height="725" alt="Uber Ride Bookings Dashboard" src="https://github.com/user-attachments/assets/67c91b54-cc85-47e9-a2af-5e651ce1d1dc" />

```

## Author

Tyrus L. | [(https://www.linkedin.com/in/tyruslaceyjr/)](https://www.linkedin.com/in/tyrusl/)
