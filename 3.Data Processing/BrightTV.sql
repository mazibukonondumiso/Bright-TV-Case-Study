--USER_PROFILE TABLE
 
--checking the dataset
SELECT*
FROM bright.tv.user_profiles
LIMIT 10;

--checking for duplicates
SELECT*,
COUNT(*) AS duplicate_count
FROM bright.tv.user_profiles
GROUP BY ALL
HAVING COUNT(*) > 1;

--counting the number of unique users
SELECT COUNT(DISTINCT UserID) AS missing_products
FROM bright.tv.user_profiles;

--checking for nulls and missing values on emails 
SELECT*
FROM bright.tv.user_profiles
WHERE Email is NULL 
OR Email = ''; 

SELECT*
FROM bright.tv.user_profiles
WHERE Race is NULL 
OR Race = ''; 

--check all race categories
SELECT Race,
COUNT (*) AS total
FROM bright.tv.user_profiles
GROUP BY Race 
ORDER BY total DESC;

-- checking spaces
SELECT *
FROM bright.tv.user_profiles
WHERE race <>TRIM(Race);

--checking gender distribution
SELECT Gender,
COUNT (*) AS total
FROM bright.tv.user_profiles
GROUP BY Gender 
ORDER BY total DESC;
 
--check minimum and maximum age 
SELECT 
MIN(age) AS min_age,
MAX(age) AS max_age,
AVG(age) AS avarage_age
FROM bright.tv.user_profiles;

--check age distribution
SELECT age,
COUNT(*) AS total
FROM bright.tv.user_profiles
GROUP BY Age
ORDER BY age;

--check missing provinces (nulls and blanks)
SELECT*
FROM bright.tv.user_profiles
WHERE province is NULL
OR province ='';

--checking all available provinces
SELECT DISTINCT province 
FROM bright.tv.user_profiles
ORDER BY province;

--checking province distribution
SELECT province,
COUNT(*) total_records
FROM bright.tv.user_profiles
GROUP BY province
ORDER BY total_records;

--VIEWERSHIP TABLE

--checking the dataset
SELECT*
FROM bright.tv.viewership
LIMIT 10;

--checking for duplicates
SELECT*,
COUNT(*) AS duplicate_count
FROM bright.tv.viewership
GROUP BY ALL
HAVING COUNT(*) > 1;

-- Counting the number of distinct channels
SELECT COUNT(DISTINCT Channel2) AS unique_channels
FROM bright.tv.viewership;

--converting from UCT to South African time
SELECT*,
from_utc_timestamp(RecordDate2, 'Africa/Johannesburg') AS RecordDate_SAST
FROM bright.tv.viewership;

----------------------------------------------------------------------------------------------------
--BIG CODE joining the two tables
----------------------------------------------------------------------------------------------------
--CREATING THE FIRST CTE
WITH CTE_1 AS (
    SELECT UserID,
    Age,

--Chcking the gender colomn and replacing blanks.
 CASE
    WHEN Gender ILIKE '%none%' 
    OR Gender is NULL 
    OR TRIM(Gender)= '' 
    THEN 'Unknown'
    ELSE Gender
    END AS Gender_group,

--Checking the race colomn and replacing blanks
   CASE
    WHEN Race ILIKE '%other%'
    OR Race ILIKE '%none%' 
    OR Race is NULL 
    OR TRIM(Race)= '' 
    THEN 'Unknown'
    ELSE Race
    END as Ethnicity,

--Checking province colomn and replacing blanks
 CASE
    WHEN Province ILIKE '%none%' 
    OR Province is NULL 
    OR TRIM(Province)= '' 
    THEN 'Uncategorised'
    ELSE Province
    END as Region,
     
   --Checking the social media colomn and creating a flag for social media users
    CASE
    WHEN `Social Media Handle` IS NOT NULL
    AND TRIM(`Social Media Handle`) <>''
    AND LOWER (TRIM(`Social Media Handle`))NOT LIKE '%none%'
    THEN TRIM(`Social Media Handle`)
    ELSE 'Not provided'
    END AS Social_Media_Flag,

--checking the age colomn creating age buckects

CASE
WHEN Age = 0 THEN 'Infant'
WHEN Age BETWEEN 1 AND 12 THEN 'Pre_teen'
WHEN Age BETWEEN 13 AND 19 THEN 'Teenager'
WHEN Age BETWEEN 20 AND 35 THEN 'Youth'
WHEN Age BETWEEN 36 AND 55 THEN 'Adult'
WHEN Age BETWEEN 56 AND 75 THEN 'Middle_Aged'
WHEN Age > 75 THEN 'Elderly'
ELSE 'Unknown'
END AS Age_Buckets

FROM bright.tv.user_profiles),
------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Creating the second CTE
CTE2 
AS 
(SELECT COALESCE(UserID0,userid4) AS Userid,---combining the two user id colomns into one userid

--converting from UCT to South African time
from_utc_timestamp(RecordDate2, 'Africa/Johannesburg') AS RecordDate_SAST,

--Date Functions
RecordDate2,
DAYOFWEEK(TO_DATE(RecordDate2)) AS Num_of_Day_of_Week,----finding the number of day of the week
DAYNAME(TO_DATE(RecordDate2)) AS Day_name,----finding the name of the day of the
DATE_FORMAT(TO_DATE(RecordDate2), 'MMMM') AS Month_name,----finding the name of the month
DATE_FORMAT(TO_DATE(RecordDate2), 'yyyyMM') AS Month_id,----
(TO_DATE(RecordDate2)) AS Watch_Date,

--Display Watchtime in  SAST 
DATE_FORMAT(
    FROM_UTC_TIMESTAMP(RecordDate2, 'Africa/Johannesburg'), 'HH:mm:ss'
) AS Watch_Time,



--Case statement to determine weekend/weekday of record date
CASE
WHEN DAYNAME(TO_DATE(RecordDate2)) IN('Sat','Sun') 
THEN 'Weekend'
ELSE 'Weekday'
END AS Day_classification,

---Finding the hour in the day when a viewer watched the Bright Tv.
HOUR(RecordDate2) AS Hour_of_day,

CASE 
WHEN DATE_FORMAT(RecordDate2,'HH:mm') BETWEEN '00:01' AND '05:00' THEN 'Early_Morning'
WHEN DATE_FORMAT(RecordDate2,'HH:mm') BETWEEN '05:01' AND '09:00' THEN 'Morning'
WHEN DATE_FORMAT(RecordDate2,'HH:mm') BETWEEN '09:01' AND '12:00' THEN 'Late_Morning'
WHEN DATE_FORMAT(RecordDate2,'HH:mm') BETWEEN '12:01' AND '14:00' THEN 'Lunch_time'
WHEN DATE_FORMAT(RecordDate2,'HH:mm') BETWEEN '14:01' AND '17:00' THEN 'Afternoon'
WHEN DATE_FORMAT(RecordDate2,'HH:mm') BETWEEN '17:01' AND '20:00' THEN 'Evening'
WHEN DATE_FORMAT(RecordDate2,'HH:mm') BETWEEN '20:01' AND '23:59' THEN 'Night'
WHEN DATE_FORMAT(RecordDate2,'HH:mm') = '00:00' THEN 'Night'
ELSE 'Unclassified'
END AS Time_Buckets,

---Converting viewing duration into minutes and hours
CASE
WHEN `Duration 2` is NULL THEN 0
ELSE (HOUR(`Duration 2`)+MINUTE (`Duration 2`)/60.0 +
SECOND (`Duration 2`)/3600.0)
END AS Watch_Hours,
CASE 
WHEN `Duration 2` is NULL THEN 0
ELSE (HOUR(`Duration 2`)*60+MINUTE(`Duration 2`)+SECOND(`Duration 2`)/60.0)
END AS Watch_minutes, 

---Displaying the viewing duration watched in each categories
CASE 
WHEN DATE_FORMAT(`Duration 2`, 'HH:mm:ss') BETWEEN '00:05:00' AND '00:30:00' THEN '01. Short viewing'
WHEN DATE_FORMAT(`Duration 2`, 'HH:mm:ss') BETWEEN '00:30:01' AND '00:59:59' THEN '02. Moderate viewing'
WHEN DATE_FORMAT(`Duration 2`, 'HH:mm:ss') >'00:59:59' THEN '03.Long viewing:>60 min'
WHEN DATE_FORMAT(`Duration 2`, 'HH:mm:ss') <='00:04:59' THEN '03.No viewing'
END AS Viewing_Duration,

CASE 
WHEN UPPER(TRIM(Channel2))='SAWSEE' THEN 'Sawsee'
WHEN UPPER(TRIM(Channel2))IN ('SUPERSPORT LIVE EVENTS', 'LIVE ON SUPERSPORT','DSTV EVENTS 1')
THEN 'Live Events'
ELSE TRIM(Channel2)
END AS TV_Channel
FROM bright.tv.viewership)

-------------------------------------------------------------------------------------------------------------------
--Joining the two tables

SELECT DISTINCT COALESCE(A.Userid,B.UserID) AS
 Sub_id,
 Age,
 Gender_group,
 Ethnicity,
 Region,
 Age_Buckets,
 Social_Media_Flag,
 Num_of_Day_of_Week,
 Day_name,
 Month_name,
 Month_id,
 Watch_Date,
 Watch_Time,
 Day_classification,
 Hour_of_day,
 Time_Buckets,
 Watch_Hours,
 Watch_minutes,
 Viewing_Duration,
 Tv_Channel
FROM CTE2 A
LEFT JOIN CTE_1 B
ON A.userid=B.userID;
