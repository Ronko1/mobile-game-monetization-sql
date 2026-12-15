# Mobile Game Monetization & Player Behavior Analysis (SQL)

## Overview
This project analyzes player monetization, spending segments, and in-game session behavior in a mobile game using PostgreSQL. The goal is to understand what drives player spending and how in-game progression connects to revenue.

## Dataset & Data Integrity Note
The database contains three tables:
* `users` — player demographics (`user_id`, `country`, `os`)
* `user_purchases` — in-app purchase transactions (`user_id`, `price_usd`)
* `user_sessions` — gameplay sessions and levels completed per session (`user_id`, `level_completed`)

**Scope Decision:** During initial data validation, I found 31,643 `user_id` records in `user_purchases` that do not exist in the `users` table (orphan records). To keep demographic, financial, and behavioral metrics aligned across all queries, this analysis focuses on the **6,583 registered users** in the `users` table (of whom **6,269** are paying users, ~95.2%).

---

## Key Findings

### 1. Platform & Geography
* **OS Split:** Android accounts for ~67% of players and ~67% of revenue, while iOS accounts for ~33%. Average revenue per user is nearly identical across both platforms.
* **Country Differences:** The UK and US generate ~45% of players and 48.5% of total revenue. However, users in the **US, Germany, and Austria** spend noticeably more per player compared to emerging markets like Brazil, Poland, and Turkey.

### 2. Player Spending Segments
Paying users were segmented by cumulative spend (`total_spent`):

| Segment | Spend Range | Players | % of Paying Users | Total Revenue | % of Revenue |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **min_payer** | Up to $50 | 2,354 | 37.55% | $73,680 | 10.63% |
| **reg_payer** | $50 – $450 | 3,734 | 59.56% | $468,824 | 67.65% |
| **high_payer** | $450 – $1,000 | 142 | 2.27% | $89,719 | 12.95% |
| **whale** | Over $1,000 | 39 | 0.62% | $60,821 | 8.78% |

* **Regular payers ($50–$450)** are the core revenue engine, generating **67.65%** of all revenue. Combined with minimal payers, small-to-mid spenders account for **78.28%** of total revenue.
* **High payers and whales ($450+)** represent just **2.89%** of paying users (181 players) but generate **21.73%** of total revenue.

### 3. Gameplay Behavior vs. Spending
Connecting purchase data with `user_sessions` (using pre-aggregated CTEs to avoid many-to-many join duplication) revealed clear behavioral patterns:

| Segment | Avg Sessions | Avg Levels Completed | Avg Purchases | Avg Order Value | % Stuck Sessions (`null`) | Levels / Session |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **non_payer** | 27.5 | 2.5 | 0.0 | $0.00 | 92.43% | 0.09 |
| **min_payer** | 146.8 | 41.2 | 12.3 | $2.55 | 84.58% | 0.28 |
| **reg_payer** | 173.1 | 59.6 | 26.1 | $4.82 | 82.94% | 0.34 |
| **high_payer** | 246.2 | 127.5 | 89.9 | $7.03 | 76.78% | 0.52 |
| **whale** | 330.2 | 217.4 | 193.9 | $8.04 | 75.41% | 0.66 |

* **Engagement scales with spend:** Higher-spending players play up to 12x more sessions, buy far more frequently, and purchase larger bundles.
* **Pay-to-progress dynamic:** Over 92% of non-payer sessions end without completing a level (`null`), leading to early churn. Spending helps players push through difficult stages, cutting stuck sessions down to 75.4% for whales and increasing levels completed per session by over 7x.

---

## Recommendations
1. **Ease Early-Game Friction:** Soften difficulty in the opening levels or offer a free booster after consecutive failed sessions so new players experience progression before churning.
2. **Convert Minimal Payers to Regular Payers:** Focus monetization offers on mid-tier bundles ($10–$30) aimed at active `min_payer` users, as moving even a small share into the `reg_payer` tier drives the highest revenue lift.
3. **Prioritize High-ARPU Markets & Android Stability:** Focus user acquisition budgets on Tier-1 markets (US, Germany, Austria) while maintaining strong technical performance on Android, which holds two-thirds of the user base.

---

## Files in This Repository
* `game_monetization_analysis.sql` — Full PostgreSQL script including data validation, segmentation, and session behavior queries.


## 📊 Tableau Dashboard

### 1. Monetization Overview
![Monetization Overview](page1.png)

### 2. Revenue Drivers & Gameplay
![Revenue Drivers](page2.png)

### 3. Player Demographics
![Player Demographics](page3.png)
