/*Часть 1. Исследовательский анализ данных*/

/*1.1 Рассчитайте долю платящих игроков по всем данным и выгрузите несколько полей:
a. общее количество игроков, зарегистрированных в игре;
b. количество платящих игроков;
c. доля платящих игроков от общего количества пользователей, зарегистрированных в игре.*/

SELECT
	COUNT(*) AS total_users,
	COUNT(*) FILTER (WHERE payer = 1) AS total_payer_users,
	ROUND(COUNT(*) FILTER (WHERE payer = 1)::numeric / COUNT(*),4) AS share_users
FROM fantasy.users

/*total_users|total_payer_users|share_users|
-----------+-----------------+-----------+
      22214|             3929|     0.1769|*/

-- В игре зарегистрировано 22 214 пользователей, платящих игроков 3929, доля платящих составляет 17.69%

/*1.2. Изучите, зависит ли доля платящих игроков от выбранной расы персонажа. Выведите следующие значения для каждой расы персонажа:
a. раса персонажа;
b. количество платящих игроков этой расы;
c. общее количество зарегистрированных игроков этой расы;
d. доля платящих игроков среди всех зарегистрированных игроков этой расы.*/

SELECT
	r.race,
	COUNT(*) FILTER (WHERE u.payer = 1) AS payer_users,
	COUNT(*) AS total_users,
	ROUND(COUNT(*) FILTER (WHERE u.payer = 1)::numeric / COUNT(*),4) AS share_payer_race
FROM fantasy.users AS u
JOIN fantasy.race AS r ON u.race_id = r.race_id
GROUP BY r.race 
ORDER BY share_payer_race DESC 

/*race    |payer_users|total_users|share_payer_race|
--------+-----------+-----------+----------------+
Demon   |        238|       1229|          0.1937|
Hobbit  |        659|       3648|          0.1806|
Human   |       1114|       6328|          0.1760|
Orc     |        636|       3619|          0.1757|
Northman|        626|       3562|          0.1757|
Angel   |        229|       1327|          0.1726|
Elf     |        427|       2501|          0.1707|*/

-- По представленным данным видно, что в игре существует 7 рас персонажей.
-- Доля платящих игроков для всех раз приблительно одинакова от 17% до 19%.
-- Больше всего пользователи выбирают персонажа Human 6328.
-- Отвечая на посталвенный вопрос, доля платящих игроков не зависит от расы персонажа.


/*Задача 2. Исследование внутриигровых покупок*/

SELECT 
	COUNT(*) AS total_purchases,
	SUM(amount) AS total_amount,
	MIN(amount) AS min_amount,
	MAX(amount) AS max_amount,
	ROUND(AVG(amount)::NUMERIC,4) AS avg_amount,
	PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY amount)AS median,
	round(stddev(amount)::NUMERIC,4) AS stddev
FROM fantasy.events

/*total_purchases|total_amount|min_amount|max_amount|avg_amount|median|stddev   |
---------------+------------+----------+----------+----------+------+---------+
        1307678|   686615040|       0.0|  486615.1|  525.6920| 74.86|2517.3454|*/

-- Среднее больше медианы, что указывает на правостороннюю ассметрию, среднее 525 больше медианы 74.
-- Это говорит о том, что существуют дорогие покупки пользователей, но в основном пользователи совершают дешевые покупки.
-- Высокое значение стандратного отклонение это доказывает.


-- 2.2: Аномальные нулевые покупки:

SELECT 
	COUNT(*) FILTER (WHERE amount = 0) AS total_amount_0,
	COUNT(*) AS total_purchases,
	ROUND(COUNT(*) FILTER (WHERE amount = 0)::numeric / COUNT(*),4) AS share_amount_0
FROM fantasy.events

/*total_amount_0|total_purchases|share_amount_0|
--------------+---------------+--------------+
           907|        1307678|        0.0007|*/

-- В игре присутствуют аномальные покупки с нулевой стоимостью, их доля составляет меньше 1% от всех покупок.

SELECT 
	i.game_items
FROM fantasy.events AS e
JOIN fantasy.items AS i ON e.item_code = i.item_code
WHERE e.amount = 0

/*game_items     |
---------------+
Book of Legends|
Book of Legends|
Book of Legends|
Book of Legends|
Book of Legends|
Book of Legends|
Book of Legends|*/

-- Все 907 предметов относится к Book of Legends. Можно предпложить, что данный предмет дается за определнную активность в игре.

-- 2.3: Популярные эпические предметы:

SELECT
	i.game_items,
	COUNT(*) AS total_purchases,
	ROUND(COUNT(*)::numeric / SUM(COUNT(*)) OVER(),4) AS share_sales,
	COUNT(DISTINCT e.id) AS total_buers,
	ROUND(COUNT(DISTINCT e.id)::numeric / (SELECT COUNT(DISTINCT id )FROM fantasy.events WHERE amount > 0),4) AS share_users_purchases
FROM fantasy.items i 
LEFT JOIN fantasy.events AS e ON i.item_code = e.item_code
WHERE e.amount > 0
GROUP BY i.game_items
ORDER BY total_purchases DESC

/*game_items               |count_purchases|count_buyers|sales_percent|percent_buyers|
-------------------------+---------------+------------+-------------+--------------+
Book of Legends          |        1004516|       12194|       0.7687|        0.8841|
Bag of Holding           |         271875|       11968|       0.2081|        0.8677|
Necklace of Wisdom       |          13828|        1627|       0.0106|        0.1180|
Gems of Insight          |           3833|         926|       0.0029|        0.0671|
Treasure Map             |           3084|         753|       0.0024|        0.0546|
Silver Flask             |            795|         633|       0.0006|        0.0459|
Amulet of Protection     |           1078|         445|       0.0008|        0.0323|
Glowing Pendant          |            563|         354|       0.0004|        0.0257|
Strength Elixir          |            580|         331|       0.0004|        0.0240|*/

-- Наиболее попопулярными эпическими предметами по покупками являются Book of Legends и Bag of Holding,
-- Доля игроков купивших данные предметы составляет 88% и 86% соответсвенно.



-- Часть 2. Решение ad hoc-задачи
-- Задача: Зависимость активности игроков от расы персонажа:

WITH useful_purchase AS (
	SELECT
		id,
		amount
	FROM fantasy.events
	WHERE amount>0 
),
purchase_stats AS (
	SELECT
		id,
		COUNT(*) AS count_purchase, 
		SUM(amount) AS total_amount_spent 
	FROM useful_purchase
	GROUP BY id
),
user_stats AS (
	SELECT
		u.race_id,
		u.payer,
		s.count_purchase,
		s.total_amount_spent 
	FROM fantasy.users AS u 
	LEFT JOIN purchase_stats AS s ON u.id = s.id
),
group_race AS (
	SELECT
		race_id,
		COUNT(*) AS total_players,
		COUNT(count_purchase) AS count_buyers, 
		COUNT(CASE WHEN payer = 1 AND count_purchase>0 THEN 1 END) AS paing_players, 
		SUM(COALESCE(count_purchase,0)) AS total_purchase, 
		SUM(COALESCE(total_amount_spent,0)) AS total_spent, 
		AVG(count_purchase) AS avg_purchase_buyer, 
		AVG(total_amount_spent) AS avg_total_spent_buyer
	FROM user_stats 
	GROUP BY race_id 
)
SELECT
	r.race,
	g.total_players,
	COALESCE(g.count_buyers,0) AS paying_players, 
	ROUND(COALESCE(g.count_buyers,0)::numeric  / g.total_players,2) AS share_buyers, 
	ROUND(COALESCE(g.paing_players,0)::numeric  / CASE WHEN g.count_buyers = 0 THEN NULL ELSE g.count_buyers END,4) AS share_paying_players_purchase,
	ROUND(COALESCE(g.avg_purchase_buyer,0),2) AS avg_purchase_buyer, 
	ROUND(COALESCE(g.total_spent,0)::NUMERIC / CASE WHEN g.total_purchase = 0 THEN NULL ELSE g.total_purchase END,2) AS avg_cost_per_purchase, 
	ROUND(COALESCE(g.avg_total_spent_buyer,0)::numeric,2) AS avg_total_spent_per_buyer 
FROM group_race AS g
JOIN fantasy.race AS r ON g.race_id = r.race_id 
ORDER BY g.total_players DESC

/*race    |total_players|paying_players|share_buyers|share_paying_players_purchase|avg_purchase_buyer|avg_cost_per_purchase|avg_total_spent_per_buyer|
--------+-------------+--------------+------------+-----------------------------+------------------+---------------------+-------------------------+
Human   |         6328|          3921|        0.62|                       0.1801|            121.40|               403.13|                 48941.01|
Hobbit  |         3648|          2266|        0.62|                       0.1770|             86.13|               552.90|                 47620.92|
Orc     |         3619|          2276|        0.63|                       0.1740|             81.74|               510.90|                 41760.04|
Northman|         3562|          2229|        0.63|                       0.1821|             82.10|               761.50|                 62520.66|
Elf     |         2501|          1543|        0.62|                       0.1627|             78.79|               682.34|                 53761.65|
Angel   |         1327|           820|        0.62|                       0.1671|            106.80|               455.68|                 48668.65|
Demon   |         1229|           737|        0.60|                       0.1995|             77.87|               529.06|                 41197.38|*/
