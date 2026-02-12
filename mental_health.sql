/*
Project: Employee Mental Health & Productivity Analysis
Description: Data cleaning, feature engineering, and exploratory data analysis performed using SQL.
Analyst: Thankgod Obiekezie
Date: February 2026
Tools Used: SQL
*/

SELECT 
	*
FROM mental_health;

-- =========================
-- DATA STAGING
-- =========================
CREATE TABLE mental_staging
SELECT 
	*
FROM mental_health;

-- =========================
-- DATA CLEANING, STANDARDIZATION AND FEATURE ENGINEERING
-- =========================
SELECT 
	*
FROM mental_staging;

-- CHECK FOR DUPLICATES
WITH duplicate_records AS(
	SELECT 
		*, 
        ROW_NUMBER() OVER(
			PARTITION BY 
				age, 
                gender, 
                employment_status, 
                work_environment, 
                mental_health_history, 
                seeks_treatment, 
                stress_level, 
                sleep_hours, 
                physical_activity_days, 
                depression_score, 
                productivity_score
		) AS indicator
	FROM mental_staging
)
SELECT 
	*
FROM duplicate_records
WHERE indicator > 1;
-- NO DUPLICATE WAS FOUND

-- Round up sleep hours to a whole number
SELECT 
	sleep_hours, 
    ROUND(sleep_hours, 0)
FROM mental_staging;

-- Update the sleep_hours column
UPDATE mental_staging
SET 
	sleep_hours = ROUND(sleep_hours, 0);

-- Round up productivity_score to a whole number as well
SELECT 
	productivity_score, 
    ROUND(productivity_score, 0)
FROM mental_staging;

-- Update the productivity_score
UPDATE mental_staging
SET 
	productivity_score = ROUND(productivity_score, 0);

-- Replace Yes with 1 and No with 0
UPDATE mental_staging 
SET 
	mental_health_history = REPLACE(mental_health_history, 'Yes', 1);

UPDATE mental_staging 
SET 
	mental_health_history = REPLACE(mental_health_history, 'No', 0);

UPDATE mental_staging 
SET 
	seeks_treatment = REPLACE(seeks_treatment, 'Yes', 1);

UPDATE mental_staging 
SET 
	seeks_treatment = REPLACE(seeks_treatment, 'No', 0);

-- Check for nulls or empty or Nan values >>>>>
SELECT 
	*
FROM mental_staging
WHERE age IS NULL 
	OR age = ' ';

SELECT 
	*
FROM mental_staging
WHERE gender IS NULL 
	OR gender = ' ';

SELECT 
	*
FROM mental_staging
WHERE employment_status IS NULL 
	OR employment_status = ' ';

-- NO NULL OR BLANK ENTRY OR VALUES WERE FOUND
-- NO UNNECCESSARY COLUMNS OR ROWS 


-- =========================
-- EXPLORATORY DATA ANALYSIS
-- =========================
/*Lets say for instance, an organization wants to understand how mental health risk levels impact employee's productivity and which factors mitigate productivity loss.
Based on this premise, we would be considering just participants that are employed.*/

-- DELETE PARTICIPANTS WITH ANY OTHER EMPLOYMENT STATUS OTHER THAN EMPLOYED
DELETE
FROM mental_staging
WHERE employment_status = 'Student' 
	OR employment_status = 'Self-employed' 
    OR employment_status = 'Unemployed';

-- LETS CONSIDER THE AGE BRACKET OF THE EMPLOYEES
SELECT 
	MAX(age),
    MIN(age)
FROM mental_staging;
-- The age bracket of the employees ranges from 18 to 65 years

-- THE DIFFERENT GENDER TYPES OF THE EMPLOYEES
SELECT 
	gender, 
    COUNT(gender)
FROM mental_staging
GROUP BY gender; 
-- We have males - 2653, females - 2637, non-binary - 305, and 273 undeclared employes.

-- THE WORK ENVIRONMENT TYPE OF THE EMPLOYEES
SELECT 
	work_environment, 
	COUNT(work_environment)
FROM mental_staging
GROUP BY work_environment;
-- This returns 2947 on-site employees, 1754 remote employees, and 1167 hybrid employees

-- QUESTION 1: HOW IS MENTAL HEALTH RISK LEVEL ASSOCIATED WITH PRODUCTIVITY SCORES?
/*We have 3 cadre of mental health risk - high, medium, and low. We also have a maximum productivity score of 100.
For the purpose of this analysis, lets assume that the organizations sets the minimum productivity score at 70.
And we would consider only employees who are at medium and high level of mental health risk.*/

SELECT 
	mental_health_risk, 
    COUNT(mental_health_risk)
FROM mental_staging
GROUP BY mental_health_risk;
-- 1403 employees have a high mental health risk, 3448 have a medium mental health risk, and 1017 have a low mental health risk 

WITH pss AS(
	SELECT 
		mental_health_risk, 
		productivity_score,
		CASE
			WHEN mental_health_risk = 'High'AND productivity_score < 70 THEN 'Affected'
			WHEN mental_health_risk = 'High'AND productivity_score >= 70 THEN 'Not Affected'
			WHEN mental_health_risk = 'Medium'AND productivity_score < 70 THEN 'Affected'
			WHEN mental_health_risk = 'Medium'AND productivity_score >= 70 THEN 'Not Affected'
			ELSE 'Not Applicable'		
		END AS Status
	FROM mental_staging
),
percent_pss AS(
	SELECT 
		Status, 
        COUNT(status) AS Number_of_employees
	FROM pss
	GROUP BY Status
)
SELECT 
	*, 
    ROUND(Number_of_employees * 100/SUM(Number_of_employees) OVER(), 0) AS Status_percentage
FROM percent_pss;
/*33% of the employees had either a medium or high mental risk level and also scored less than 70 on productivity.
50% of the employees with either a high or medium mental health risk level scored or passed the 70th productivity mark.
17% of the employees were outliers. They all had a low mental health risk level, and hence were not considered irrespective of their productivity score.*/


-- QUESTION 2: AMONG AT-RISK EMPLOYEES WHO ARE ALREADY UNDERPERFORMING, ARE LIFESTYLE AND SOCIAL FACTORS ASSOCIATED WITH DIFFERENCES IN PRODUCTIVITY?
/*In this analysis, “influence on productivity” refers to whether sleep, physical activity, and social support are associated with productivity differences among employees with elevated mental health risk.
The analysis focuses only on employees with medium or high mental health risk, with productivity_score of less than 70.
We assess whether higher levels of sleep, social support, or physical activity are linked to higher productivity within these risk groups.*/

With levels AS(
	SELECT 
		mental_health_risk, 
        productivity_score,
		CASE
			WHEN sleep_hours BETWEEN 0 AND 3 THEN 'Low'
			WHEN sleep_hours BETWEEN 4 AND 6 THEN 'Medium'
			WHEN sleep_hours BETWEEN 7 AND 10 THEN 'High'
		END AS sleep_levels,
		CASE 
			WHEN physical_activity_days BETWEEN 0 AND 3 THEN 'Low'
			WHEN physical_activity_days BETWEEN 4 AND 6 THEN 'Medium'
			WHEN physical_activity_days BETWEEN 7 AND 10 THEN 'High'
		END AS physical_activity_levels,
		CASE
			WHEN social_support_score BETWEEN 0 AND 39 THEN 'Low'
			WHEN social_support_score BETWEEN 40 AND 69 THEN 'Medium'
			WHEN social_support_score BETWEEN 70 AND 100 THEN 'High'
		END AS social_support_levels
	FROM mental_staging
)
SELECT 
	*
FROM levels
WHERE mental_health_risk IN ('High', 'Medium') 
	AND productivity_score < 70;
-- This returns a low, medium and high levels for the three factors, and the employees in focus are medium and high mental health risk employees.

-- For each factor, we compare average productivity score among each level
CREATE TEMPORARY TABLE at_risk_lifestyle_levels
(With levels AS(
	SELECT 
		mental_health_risk, 
		productivity_score,
		CASE
			WHEN sleep_hours BETWEEN 0 AND 3 THEN 'Low'
			WHEN sleep_hours BETWEEN 4 AND 6 THEN 'Medium'
			WHEN sleep_hours BETWEEN 7 AND 10 THEN 'High'
		END AS sleep_levels,
		CASE 
			WHEN physical_activity_days BETWEEN 0 AND 3 THEN 'Low'
			WHEN physical_activity_days BETWEEN 4 AND 6 THEN 'Medium'
			WHEN physical_activity_days BETWEEN 7 AND 10 THEN 'High'
		END AS physical_activity_levels,
		CASE
			WHEN social_support_score BETWEEN 0 AND 39 THEN 'Low'
			WHEN social_support_score BETWEEN 40 AND 69 THEN 'Medium'
			WHEN social_support_score BETWEEN 70 AND 100 THEN 'High'
		END AS social_support_levels
	FROM mental_staging
)
SELECT 
	*
FROM levels
WHERE mental_health_risk IN ('High', 'Medium') 
	AND productivity_score < 70
);

SELECT 
	*
FROM at_risk_lifestyle_levels;

-- THE FIRST FACTOR - sleep_levels
SELECT 
	mental_health_risk, 
    sleep_levels, 
    MAX(productivity_score), 
    MIN(productivity_score), 
    ROUND(
		AVG(productivity_score), 
        0
	) AS AVG_productivity_score
FROM at_risk_lifestyle_levels
GROUP BY 
	mental_health_risk, 
    sleep_levels
ORDER BY mental_health_risk;
-- The avg productivity score remains the same among all 3 levels of the sleep factor - in high mental health risk employees and slightly varies in medium mental health risk employees.
-- This suggests that sleep duration was not strongly associated with productivity differences within these at-risk employees, although slightly lower maximum productivity was observed among those with the lowest sleep range (0–3 hours).


-- THE SECOND FACTOR - physical_activity_levels
SELECT 
	mental_health_risk, 
	physical_activity_levels, 
    MAX(productivity_score), 
    MIN(productivity_score), 
    ROUND(
		AVG(productivity_score), 
        0
	) AS AVG_productivity_score
FROM at_risk_lifestyle_levels
GROUP BY 
	mental_health_risk, 
    physical_activity_levels
ORDER BY mental_health_risk;
-- Average productivity scores showed minimal variation across physical activity levels in both high- and medium-risk employees. 
-- The maximum and minimum productivity values were also comparable across groups. 
-- This indicates no clear association between physical activity frequency and productivity differences within this at-risk population.


-- THE THIRD FACTOR - social_support_score
SELECT 
	mental_health_risk, 
    social_support_levels, 
    MAX(productivity_score), 
    MIN(productivity_score), 
    ROUND(
		AVG(productivity_score), 
        0
	) AS AVG_productivity_score
FROM at_risk_lifestyle_levels
GROUP BY 
	mental_health_risk, 
    social_support_levels
ORDER BY mental_health_risk;
-- The avg productivity score remains the same among all 3 levels of the social_support_levels- in high mental health risk employees, and slightly varies in medium mental health risk employees. 
-- Also the social support levels had fairly the same maximum and minimum productivity scores.
-- This suggests that social support level was not strongly associated with productivity variation in this dataset.

/*Among employees with medium and high mental health risk, sleep duration, physical activity, and social support levels showed little to no association with differences in productivity scores. 
This suggests that, within this at-risk group, productivity variation may be more strongly linked to mental health severity than to these lifestyle or social factors.
Also because the dataset does not include time-based sequencing, it is not possible to determine whether treatment-seeking behavior or lifestyle factors preceded changes in productivity. 
Therefore, findings are interpreted as associations rather than causal effects.*/


-- QUESTION 3: DO AT-RISK EMPLOYEES WHO REPORT SEEKING TREATMENT SHOW DIFFERENT PRODUCTIVITY PATTERNS COMPARED TO THOSE WHO DO NOT?

SELECT 
	mental_health_risk, 
    seeks_treatment, 
    COUNT(seeks_treatment) AS no_of_employees, 
    ROUND(
		COUNT(seeks_treatment) * 100 / SUM(COUNT(seeks_treatment)) OVER(), 
        0
	) AS percentage_no_of_employees 
FROM mental_staging
WHERE mental_health_risk IN ('High', 'Medium')
GROUP BY 
	mental_health_risk, 
    seeks_treatment
ORDER BY seeks_treatment DESC;
-- This returns the number of employees, with a medium and high mental health risk (at-risk employees), who sought treatment and those who didn't.
-- 40 percent of at-risk employees sought treatment, whereas 60 percent of them did not...

-- Hence we'd try to ascertain if a higher productivity score is associated with those who sought treatment as opposed to those who didn't.
SELECT
	mental_health_risk,
    seeks_treatment,
    ROUND(
		AVG(productivity_score), 
        0
	),
    MAX(productivity_score),
    MIN(productivity_score)
FROM
	mental_staging
WHERE mental_health_risk IN ('High', 'Medium') 
	AND productivity_score < 70
GROUP BY
	mental_health_risk,
    seeks_treatment
ORDER BY seeks_treatment DESC;
-- This returns almost equal productivity score for at-risk employees who sought treatment as well as for those who did not seek treatment.
-- Hence there seems to be no association between treatment and increased productivity score.
-- Because the dataset does not include time-based sequencing, it is not possible to determine whether treatment-seeking behavior or lifestyle factors preceded changes in productivity. 
-- Therefore, findings are interpreted as associations rather than causal effects.


-- QUESTION 4: WHICH REPORTED CONDITION (STRESS, ANXIETY, OR DEPRESSION) SHOWS THE STRONGEST ASSOCIATION WITH PRODUCTIVITY SCORES?

SELECT 
	MAX(depression_score)
FROM mental_staging;
-- This returns a maximum depression score of 30

SELECT 
	MAX(anxiety_score)
FROM mental_staging;
-- This returns a maximum anxiety score of 21

SELECT 
	MAX(stress_level)
FROM mental_staging;
-- This returns a maximum stress level of 10

-- DEPRESSION_SCORE
WITH depression AS (
	SELECT 
		depression_score,
		CASE
			WHEN depression_score BETWEEN 0 AND 10 THEN 'Low'
			WHEN depression_score BETWEEN 11 AND 20 THEN 'Middle'
			WHEN depression_score BETWEEN 21 AND 30 THEN 'High'
		END AS depression_score_levels,
		productivity_score
	FROM mental_staging
)
SELECT 
	depression_score_levels,
	ROUND(
		AVG(productivity_score), 
        0
	) AS avg_productivity_score, 
    MAX(productivity_score) AS max_productivity_score, 
    MIN(productivity_score) AS min_productivity_score 
FROM depression
GROUP BY depression_score_levels
ORDER BY avg_productivity_score DESC;
-- Average productivity score actually decreases as depression score levels moved from low to high.
-- The same trend is observed in the maximum and minimum productivity score columns
-- This seems to suggest that there is an association between the depression scores of the employees and their productivity scores.


-- ANXIETY_SCORE
WITH anxiety AS (
	SELECT 
		anxiety_score,
		CASE
			WHEN anxiety_score BETWEEN 0 AND 7 THEN 'Low'
			WHEN anxiety_score BETWEEN 8 AND 14 THEN 'Middle'
			WHEN anxiety_score BETWEEN 15 AND 21 THEN 'High'
		END AS anxiety_score_levels,
		productivity_score
	FROM mental_staging
)
SELECT 
	anxiety_score_levels,
	ROUND(
		AVG(productivity_score), 
        0
	) AS avg_productivity_score, 
    MAX(productivity_score) AS max_productivity_score, 
    MIN(productivity_score) AS min_productivity_score 
FROM anxiety
GROUP BY anxiety_score_levels
ORDER BY avg_productivity_score DESC;
-- No variation in score was seen in average productivity as anxiety score levels moved from low to high.
-- Maximum and minimum productivity score were also consistent relative to anxiety score levels.
-- There seems to be no association between anxiety score of the employees and their productivity scores.


-- STRESS_LEVEL
WITH stress AS (
	SELECT 
		stress_level,
		CASE
			WHEN stress_level BETWEEN 0 AND 3 THEN 'Low'
			WHEN stress_level BETWEEN 4 AND 6 THEN 'Middle'
			WHEN stress_level BETWEEN 7 AND 10 THEN 'High'
		END AS stress_score_levels,
		productivity_score
	FROM mental_staging
)
SELECT 
	stress_score_levels,
	ROUND(
		AVG(productivity_score), 0
	) AS avg_productivity_score, 
    MAX(productivity_score) AS max_productivity_score, 
    MIN(productivity_score) AS min_productivity_score 
FROM stress
GROUP BY stress_score_levels
ORDER BY avg_productivity_score DESC;
-- There seems to be no association between stress level and the productivity scores of the employees.
-- In conclusion, depression score is the only reported condition that shows an association with the productivity scores of the employees.


-- QUESTION 5: IS WORK ENVIRONMENT (REMOTE, HYBRID, ON-SITE) ASSOCIATED WITH DIFFERENCES IN PRODUCTIVITY OR MENTAL HEALTH RISK LEVELS?

SELECT 
	work_environment,
    COUNT(work_environment) AS no_of_employees,
    ROUND(
		AVG(productivity_score), 
        0
	) AS avg_productivity_score, 
    MAX(productivity_score) AS max_productivity_score, 
    MIN(productivity_score) AS min_productivity_score 
FROM mental_staging
GROUP BY work_environment;
-- No variation in maximum and average productivity score and a slight variation in minimum productivity score
-- This suggests that the work setting (remote, hybrid, on-site) is not associated with productivity.


SELECT
	mental_health_risk,
    work_environment,
    COUNT(work_environment) AS number_of_employees,
	SUM(COUNT(work_environment)) OVER(PARTITION BY mental_health_risk) AS total_at_risk_employees,
	ROUND(
		COUNT(work_environment) * 100 / SUM(COUNT(work_environment)) OVER(PARTITION BY mental_health_risk), 
        0
	) AS at_risk_percentage
FROM mental_staging
GROUP BY
	mental_health_risk, 
    work_environment
ORDER BY mental_health_risk;
-- In each mental health risk level ie high, low, and medium, we have the highest number of at-risk employees as employees who work on-site as opposed to any other work environment.
-- Hence we can say that work environment is associated with mental health risk levels


-- QUESTION 6: ARE THERE GENDER DIFFERENCES IN MENTAL HEALTH RISK LEVELS AND PRODUCTIVITY SCORES AMONG EMPLOYEES?
SELECT 
	gender, 
    COUNT(gender)
FROM mental_staging
GROUP BY gender;
    
SELECT 
	gender,
    mental_health_risk,
    COUNT(gender)
FROM mental_staging
GROUP BY 
	gender, 
    mental_health_risk
ORDER BY mental_health_risk;
-- Among employees classified as high mental health risk, males slightly outnumber females.
-- In contrast, females slightly outnumber males in the medium and low risk categories.
-- Employees identifying as non-binary or who prefer not to disclose their gender make up a much smaller proportion across all risk levels compared to male and female employees.
-- Overall, the observed gender differences across mental health risk levels are minimal and do not suggest a meaningful or consistent pattern.
    
SELECT 
	gender,
    ROUND(
		AVG(productivity_score), 
        0
	) AS avg_productivity_score, 
    MAX(productivity_score) AS max_productivity_score, 
    MIN(productivity_score) AS min_productivity_score 
FROM mental_staging
GROUP BY gender;
-- Overall, average, minimum, and maximum productivity scores are comparable across genders, indicating no meaningful differences in productivity performance by gender.



-- QUESTION 7: DO EMPLOYEES WITH A HISTORY OF MENTAL HEALTH CONDITIONS SHOW DIFFERENT MENTAL HEALTH RISK LEVELS OR PRODUCTIVITY SCORES COMPARED TO THOSE WITHOUT A HISTORY?

WITH positive_history AS(
	SELECT
		mental_health_risk,
		ROUND(
			AVG(productivity_score), 
            0
		) AS pmh_avg_productivity_score, 
		MAX(productivity_score) AS pmh_max_productivity_score, 
		MIN(productivity_score) AS pmh_min_productivity_score
	FROM mental_staging
WHERE mental_health_history = 1
GROUP BY mental_health_risk
),
negative_history AS
	(SELECT
		mental_health_risk,
		ROUND(
			AVG(productivity_score), 
			0
		) AS nmh_avg_productivity_score, 
		MAX(productivity_score) AS nmh_max_productivity_score, 
		MIN(productivity_score) AS nmh_min_productivity_score
	FROM mental_staging
	WHERE mental_health_history = 0
	GROUP BY mental_health_risk
)
SELECT 
	*
FROM positive_history
JOIN negative_history
		ON positive_history.mental_health_risk = negative_history.mental_health_risk;
-- Employees with a history of mental health conditions do not appear to exhibit substantially different productivity scores compared to those without such a history.

-- DO EMPLOYEES WITH A HISTORY OF MENTAL HEALTH CONDITIONS SHOW DIFFERENT MENTAL HEALTH RISK LEVELS COMPARED TO THOSE WITHOUT A HISTORY?
WITH health_history AS(
	SELECT 
		mental_health_risk,
		mental_health_history,
		CASE
			WHEN mental_health_history = 1 AND mental_health_risk IN ('High', 'Medium') THEN 'At-risk'
			WHEN mental_health_history = 1 AND mental_health_risk = 'Low' THEN 'Stable'
			WHEN mental_health_history = 0 AND mental_health_risk IN ('High', 'Medium') THEN 'New-onset'
			WHEN mental_health_history = 0 AND mental_health_risk = 'Low' THEN 'Baseline'
		END AS mental_designation
	FROM mental_staging
)
SELECT
	mental_health_history,
    mental_designation,
    COUNT(mental_designation) no_of_employees,
    ROUND(
		COUNT(mental_designation) * 100 / SUM(COUNT(mental_designation)) OVER(), 
        0
	) AS percentage_total_employees
FROM health_history
GROUP BY 
	mental_health_history,
    mental_designation
ORDER BY mental_health_history;
-- 12% of the total employees had no mental health history and currently, are at a low mental health risk level
-- 58% of the total employees had no mental health history and are currently at-risk - a medium or high mental health risk level
-- 25% of the total employees had a mental health history and are also currently at-risk - a medium or high mental health risk level
-- 5% of the total employees had a mental health history and currently are at a low mental health risk level

-- Employees with and without a history of mental health conditions are found in both low-risk and at-risk categories. 
-- A greater proportion of employees without prior history are currently at risk (58%) compared to those with a history (25%), while low-risk status is also observed in both groups (12% vs. 5%).
-- Overall, mental health history alone does not appear to determine current risk level.
