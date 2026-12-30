CREATE DATABASE customers_transactions;
UPDATE customers SET Gender = NULL WHERE GENDER = "";
UPDATE customers SET Age = NULL WHERE Age = "";
ALTER TABLE customers MODIFY AGE INT NULL;

SELECT * FROM customers;

CREATE TABLE transactions
(date_new DATE,
Id_check INT,
ID_client INT, 
Count_products DECIMAL(10,3),
Sum_payment DECIMAL(10,2));

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS (1).csv"
INTO TABLE transactions 
FIELDS TERMINATED BY ","
LINES TERMINATED BY "\n"
IGNORE 1 ROWS;

SHOW VARIABLES LIKE "secure_file_priv";

SELECT * FROM transactions;

/*список клиентов с непрерывной историей за год, 
то есть каждый месяц на регулярной основе без пропусков за указанный годовой период, 
средний чек за период с 01.06.2015 по 01.06.2016, средняя сумма покупок за месяц, 
количество всех операций по клиенту за период*/
CREATE TEMPORARY TABLE regular_clients AS 
SELECT Id_client
FROM transactions 
WHERE date_new >= "2015-06-01" AND date_new <= "2016-06-01"
GROUP BY Id_client 
HAVING COUNT(DISTINCT DATE_FORMAT(date_new, "%y-%m")) = 12;

SELECT 
t.id_client,
SUM(t.sum_payment) AS total_spendings,
COUNT(DISTINCT t.id_check) AS total_transactions,
SUM(t.sum_payment) / COUNT(DISTINCT t.id_check) AS avg_check,
SUM(t.sum_payment) / 12 AS avg_monthly
FROM transactions t
JOIN regular_clients r
ON t.id_client = r.id_client
WHERE t.date_new >= "2015-06-01" AND date_new <= "2016-06-01"
GROUP BY t.id_client;

/*средняя сумма чека в месяц*/
SELECT MONTH(date_new) AS months, AVG(sum_payment) AS avg_check
FROM transactions 
GROUP BY months 
ORDER BY months;

/*среднее количество операций в месяц*/
SELECT MONTH(date_new) as months, COUNT(DISTINCT Id_check) AS monthly_transactions
FROM transactions
GROUP BY months
ORDER BY months;

/*среднее количество клиентов, которые совершали операции*/
SELECT MONTH(date_new) as months, COUNT(DISTINCT Id_client) AS clients
FROM transactions
GROUP BY months
ORDER BY months;

/*долю от общего количества операций за год и долю в месяц от общей суммы операций*/
SELECT MONTH(date_new) AS months, 
COUNT(DISTINCT id_check) AS total_transactions,
SUM(sum_payment) AS total_sum, 
COUNT(DISTINCT id_check) * 100.0 / (SELECT COUNT(DISTINCT id_check) FROM transactions) AS count_percent,
SUM(sum_payment) * 100.0 / (SELECT SUM(sum_payment) FROM transactions) sum_percent
FROM transactions 
GROUP BY months 
ORDER BY months;

/*вывести % соотношение M/F/NA в каждом месяце с их долей затрат*/
SELECT MONTH(t.date_new) AS months, c.gender,
COUNT(DISTINCT t.id_client) AS clients,
SUM(t.sum_payment) AS total_transactions,
COUNT(DISTINCT t.id_client) * 100.0 / SUM(COUNT(DISTINCT t.id_client)) OVER (PARTITION BY MONTH(t.date_new)) AS clients_percent,
SUM(t.sum_payment) * 100.0 / SUM(SUM(DISTINCT t.sum_payment)) OVER (PARTITION BY MONTH(t.date_new)) AS spending_percent
FROM transactions t
LEFT JOIN customers c
ON t.id_client = c.id_client
GROUP BY months, c.gender
ORDER BY months, c.gender;

/*возрастные группы клиентов с шагом 10 лет и отдельно клиентов, у которых нет данной информации, 
с параметрами сумма и количество операций за весь период, и поквартально - средние показатели и %*/
CREATE TEMPORARY TABLE age_q AS 
SELECT 
YEAR(t.date_new) AS year,
QUARTER(t.date_new) AS quarter,
CASE 
WHEN c.age IS NULL THEN "NA"
ELSE CONCAT(FLOOR(c.age / 10) * 10, "-", FLOOR(c.age / 10) * 10 + 9)
END AS age_group,
SUM(t.sum_payment) AS total_sum,
COUNT(DISTINCT t.id_check) AS transactions 
FROM transactions t
LEFT JOIN customers c
ON t.id_client = c.id_client 
GROUP BY year, quarter, age_group 
ORDER BY MIN(c.age);

SELECT age_group, SUM(total_sum) AS total_sum, SUM(transactions) AS total_transactions
FROM age_q
GROUP BY age_group;

SELECT year, quarter, age_group, 
total_sum / 3 AS avg_monthly_total,
transactions / 3 AS avg_monthly_transactions,
total_sum * 100.0 / SUM(total_sum) OVER (PARTITION BY year, quarter) AS spending_percent,
transactions * 100.0 / SUM(transactions) OVER(PARTITION BY year, quarter) AS transactions_percent
FROM age_q
ORDER BY year, quarter, age_group;