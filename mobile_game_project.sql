/* Mobile games project*/

/*
In this project I'm going to analyze data set related to the gaming industry.

The data set contains 3 seperated tables all related to *paying* users in a game (almost all non-payers were seperated from the project, 5% remained):
user.csv which contains data about the users: id, join date, which OS they're using and their country.
user_sessions.csv which contains data about the users sessions in the game: session date (dt), session id, session duration and level completed (max).
user_purchases.csv which contains data about users money-spend in game: purchase date (dt) and price in USD.

My main mission in this project is to maximize the company revenue by analyzing the following things:
- Who are the most paying costumer? Where are they from? Where is optimal to target with advertisment and where is not?
- which OS are they using? Does it even matter?
- Where I suggest to put more attention? 
*/

--===================================================
--========== Tables initiating and loading ==========
--===================================================
CREATE TABLE users (
    user_id INT PRIMARY KEY,
    join_date DATE,
    os VARCHAR(50),
    country VARCHAR(50)
);

CREATE TABLE user_sessions (
    user_id INT,
    dt DATE,
    session_id INT,
    session_duration_sec INT,
    level_completed INT
);

CREATE TABLE user_purchases (
    user_id INT,
    dt DATE,
    price_usd DECIMAL(10, 2)
);
--========================================================
--========== Cleaning and Understaning the data ==========
--========================================================
select count(*) from users; -- 6584 lines in users

-- Checking for empty cells in users:
select count(*)
from users
where join_date is null or os is null or country is null; 
-- 1 empty cells in users, lets delete this line since 1 out of 6584 will not make any difference
-- I shall check this line to see if its some huge surprising "whale":

select users.user_id, sum(price_usd)
from users
left join user_purchases on users.user_id = user_purchases.user_id
where join_date is null or os is null or country is null
group by users.user_id; -- Its user 790344 and he's total spend is 20.75$, I shall delete him from all tables.

delete from users where user_id = 790344; 
delete from user_purchases where user_id = 790344;
delete from user_sessions where user_id = 790344;

--checking for empty cells in user_purchases:
select count(*)
from user_purchases
where dt is null or price_usd is null; -- The output 109, let's see how many in each column

select count(*) from user_purchases; -- The output is 236,258. Again very negligible, 0.046% of the data. I shall delete those line also.

delete from user_purchases where dt is null or price_usd is null;

--checking empty cells in user_sessions:
select count (*) from user_sessions; -- The output is 1,048,527

select count (*)
from user_sessions
where dt is null or session_duration_sec is null or level_completed is null;
--The output is 872,981 which means most lines have at least one empty cell. This is not negligible.
select count (*)
from user_sessions
where level_completed is null; --Output of exactly 872,981

select count (*)
from user_sessions
where dt is null; --Output of 0

select count (*)
from user_sessions
where session_duration_sec is null; --output of 0

-- We can tell that the entire empty cells of user_sessions is from level_completed. 
-- This might suggest that those player didnt even play the game enough to complete 1 leve... Lets check that:

select
    count(DISTINCT user_id) as total_active_users,
    count(DISTINCT user_id) filter(where level_completed is not null) as users_who_completed_any_level,
    count(DISTINCT user_id) filter (where level_completed is null) as users_with_at_least_one_null_session
from user_sessions; -- We can see here that 98.8% of players have atlest one session which is not completed.
--This tells us that its completely normal and doesnt suggest that something is wrong with the dataset.
--Each time one user even opened and closed the game or maybe failed one level and quited - one line will be added to the dataset.

--Now Im not really sure if the number in the column of level_completed is the number of the level or the amount of levels completed in a streak.
--Lets check that:

select user_id, dt, session_id, session_duration_sec, level_completed
from user_sessions
where user_id = (select user_id from user_sessions where level_completed is not null limit 1)
order by dt, session_id
limit 15;
--This shows theat the number of the levels go up, down and null which means for 100% that this is the amout of levels completed in one single session.

--====================================================================
--========== Understanding and Characterizing The Players ==========
--====================================================================
select count(distinct country) from users; --Players are coming from 124 different countries

select u.country, count(distinct u.user_id) as users_count, 
    round(count(distinct u.user_id) * 100.0 / sum(count(distinct u.user_id)) over(), 2) as pct_of_users,
    round(coalesce(sum(p.price_usd), 0) * 100.0 / sum(sum(p.price_usd)) over(), 2) as pct_of_revenue
from users u
left join user_purchases p on u.user_id = p.user_id
group by u.country
order by users_count desc
limit 15;
--This query shows a very clear picture: the precentege of users from each country is almost identical to the amout of total revenue in precenteges that is coming from this country
-- 51.47% of users are coming from UK, US and Germany while 57.22% of the revenue also comes from those 3 countries.
-- The rest of the players are coming from different countries around the world with 0.1% to 2% from each one. 

with paying_users as (
    select 
        user_id,
        sum(price_usd) as total_spent
    from user_purchases
    group by user_id
)
select 
    min(total_spent) as min_spent,
    round(avg(total_spent), 2) as avg_spent_arppu,
    round(percentile_cont(0.5) within group (order by total_spent)::numeric, 2) as median_spent,
    max(total_spent) as max_spent
from paying_users;
--This query shows the total spent of each player and divide it into: minimum, average, median and maximum.
--Minimum is 0.62, average is 25.4, median is 5.9 and maximum is 4308.
--The diffrences between average and median + the maximum amount tells us that some players might be very highly-paying users. 

select 
    u.os,
    count(distinct u.user_id) as users_count,
    round(count(distinct u.user_id) * 100.0 / sum(count(distinct u.user_id)) over(), 2) as pct_of_users,
    round(coalesce(sum(p.price_usd), 0), 2) as total_revenue,
    round(coalesce(sum(p.price_usd), 0) * 100.0 / sum(sum(p.price_usd)) over(), 2) as pct_of_revenue
from users u
left join user_purchases p on u.user_id = p.user_id
group by u.os
order by total_revenue desc;
--64.8% of players has Android and 35.2% has iOS, again, the precentages of revenue are also the same and goes along with the precentages of player,
--with 63.2% of revenue from Androind and 36.8% from iOS.
--Which means that other than that 2/3 of players are from Android and 1/3 are from iOS - no OS shows outstanding amount of revenue.

with paying_users as (
    select 
        p.user_id,
        sum(p.price_usd) as total_spent
    from user_purchases p
    join users u on p.user_id = u.user_id
    group by p.user_id
)
select 
    case 
        when total_spent <= 50 then 'min_payer'
        when total_spent <= 450 then 'reg_payer'
        when total_spent <= 1000 then 'high_payer'
        else 'whale'
    end as player_segment,
    count(*) as physical_players_count,
    round(count(*) * 100.0 / sum(count(*)) over(), 2) as pct_of_paying_users,
    round(sum(total_spent), 2) as total_revenue,
    round(sum(total_spent) * 100.0 / sum(sum(total_spent)) over(), 2) as pct_of_revenue
from paying_users
group by 1
order by min(total_spent);
--Contrary to what I thought, the "whales" only 8.8% of the revenue while min_payers and reg_payers together are more than 3/4 of the revenue!
--This means that no group should be ignored, nor should any group be given less attention.

--==================================================================
--========== Gameplay behavior & Monetization Correlation ==========
--==================================================================

--This part of the project will check for correlation between gaming time to money-spending.

with purchase_summary as (
    select 
        u.user_id,
        coalesce(sum(p.price_usd), 0) as total_spent,
        count(p.user_id) as purchase_count
    from users u
    left join user_purchases p on u.user_id = p.user_id
    group by u.user_id
),
session_summary as (
    select 
        u.user_id,
        count(s.user_id) as session_count,
        coalesce(sum(s.level_completed), 0) as total_levels
    from users u
    left join user_sessions s on u.user_id = s.user_id
    group by u.user_id
)
select 
    case 
        when ps.total_spent = 0 then 'non_payer'
        when ps.total_spent <= 50 then 'min_payer'
        when ps.total_spent <= 450 then 'reg_payer'
        when ps.total_spent <= 1000 then 'high_payer'
        else 'whale'
    end as player_segment,
    count(*) as players_count,
    round(avg(ss.session_count), 1) as avg_sessions,
    round(avg(ss.total_levels), 1) as avg_levels_completed,
    round(avg(ps.purchase_count), 1) as avg_purchases,
    round(coalesce(sum(ps.total_spent) / nullif(sum(ps.purchase_count), 0), 0), 2) as avg_order_value_usd
from purchase_summary ps
join session_summary ss on ps.user_id = ss.user_id
group by 1
order by min(ps.total_spent);
--This query is very important. Its shows hard correlation between amount of levels completed and average sessions to being related to higher paying group.

--Now lets check what's the actual economic engine, and to be more spesific - does paying money helps you move forward in the game or not.
with purchase_summary as (
    select 
        u.user_id,
        coalesce(sum(p.price_usd), 0) as total_spent
    from users u
    left join user_purchases p on u.user_id = p.user_id
    group by u.user_id
),
session_summary as (
    select 
        u.user_id,
        count(s.user_id) as session_count,
        count(s.user_id) filter (where s.level_completed is null) as stuck_sessions,
        coalesce(sum(s.level_completed), 0) as total_levels
    from users u
    left join user_sessions s on u.user_id = s.user_id
    group by u.user_id
)
select 
    case 
        when ps.total_spent = 0 then 'non_payer'
        when ps.total_spent <= 50 then 'min_payer'
        when ps.total_spent <= 450 then 'reg_payer'
        when ps.total_spent <= 1000 then 'high_payer'
        else 'whale'
    end as player_segment,
    count(*) as players_count,
    round(coalesce(sum(ss.stuck_sessions) * 100.0 / nullif(sum(ss.session_count), 0), 0), 2) as pct_stuck_sessions,
    round(coalesce(sum(ss.total_levels) * 1.0 / nullif(sum(ss.session_count), 0), 0), 2) as avg_levels_per_session,
    round(coalesce(sum(ss.total_levels) * 1.0 / nullif(sum(ps.total_spent), 0), 0), 2) as levels_per_dollar
from purchase_summary ps
join session_summary ss on ps.user_id = ss.user_id
group by 1
order by min(ps.total_spent);
--Also here, the picture is very clear - paying more means moving faster and being stuck less at levels.


--==============================================
--========== Key findings & Takeaways ==========
--==============================================
/*
1. Platform (os):
android makes up about two-thirds of the players and two-thirds of the revenue (~67%), 
and ios makes up the rest (~33%). average revenue per player is basically the same 
on both platforms.

2. Countries:
the uk and the us bring in about 45% of the players and 48.5% of total revenue. 
however, players from the us, germany, and austria spend noticeably more per person 
compared to countries like brazil, poland, and turkey.

3. Spending segments:
- regular payers ($50-$450) are the backbone of the game: they are 59.6% of paying 
  users and generate 67.7% of total revenue ($468.8k).
- combined with minimal payers (up to $50), regular and small spenders bring in 
  78.3% of all revenue.
- high payers and whales ($450+) are only 2.9% of paying users (181 players), 
  yet they generate 21.7% of total revenue ($150.5k).

4. Gameplay vs. spending:
- players who spend more also play more sessions (from 27.5 sessions for non-payers 
  up to 330.2 for whales), complete more levels, buy more often, and pick more 
  expensive bundles.
- the game is tough: 92.4% of non-payer sessions end without completing a single 
  level (null), which likely causes them to quit early. paying players use purchases 
  to push through hard levels, cutting stuck sessions down to 75.4% for whales and 
  increasing levels completed per session by more than 7x (from 0.09 to 0.66).

What I would do next (recommendations):
- reduce early frustration: ease the difficulty in the first few levels or offer a 
  free booster after a few failed attempts so new players don't churn before buying.
- focus on mid-tier bundles: since regular payers drive almost 68% of revenue, 
  creating targeted $10-$30 offers to move minimal payers up a tier is the biggest 
  growth opportunity.
- marketing & tech focus: prioritize user acquisition in high-value countries (us, 
  germany, austria) while keeping android stability top priority since it holds 
  most of the player base.
*/