# Movie Analysis with PostgreSQL

## Business Context
Company A is a US-based streaming platform that charges a low annual fee of $19.99 
and allows users to rent movies at discounted rates. The company is focused on growing 
users in English-speaking countries and has two key initiatives:
1. Produce new exclusive movies to differentiate the platform
2. Personalize the platform experience via Product & Marketing

## Problem Statement
As a Data Analyst brought into Company A, I was tasked with:
1. Finding insights on customer preferences to determine which movie genre to produce
2. Building curated user data tables to enable personalization efforts

## Dataset
- **movies_metadata.csv** — 45,466 movies with budget, revenue, genres, release date
- **ratings_small.csv** — 100,004 ratings from 671 users across 9,066 movies
- **Source:** [The Movies Dataset — Kaggle](https://www.kaggle.com/datasets/rounakbanik/the-movies-dataset)

## Tools & Technologies
- **Database:** PostgreSQL 18
- **Query Tool:** pgAdmin 4
- **Concepts Used:** CTEs, Window Functions, JSON Parsing, Views, 
  Subqueries, Aggregations, DENSE_RANK, STRING_AGG, TO_TIMESTAMP

## Data Preparation
- Parsed raw JSON genres column using `regexp_replace` and `jsonb_array_elements`
- Removed 29 duplicate movie IDs discovered during exploration
- Filtered 5 target genres — Family, Comedy, Crime, Action, Thriller
- Removed movies with zero budget or zero revenue
- Identified long term users — active 10+ days, rated 48+ movies

## Goals & Findings

### Goal 1 — Revenue Analysis
**Question:** Which genre has the highest probability of success based on revenue?

#### Single Genre Results
| Genre | Total Movies | Success Rate | Avg Gross Profit |
|-------|-------------|--------------|-----------------|
| Family | 271 | 40.22% | $106M |
| Action | 686 | 32.94% | $80M |
| Comedy | 1796 | 32.91% | $22M |
| Crime | 212 | 31.60% | $14M |
| Thriller | 972 | 28.70% | $20M |

#### Multiple Genre Results
| Genre Combo | Total Movies | Success Rate | Avg Gross Profit |
|-------------|-------------|--------------|-----------------|
| Comedy & Family | 347 | 47.55% | $97M |
| Comedy & Crime | 122 | 37.70% | $28M |
| Action & Thriller | 562 | 37.01% | $56M |
| Action & Crime | 110 | 32.73% | $35M |
| Crime & Thriller | 356 | 32.30% | $20M |

**Conclusion:** Family is the recommended genre with 40.22% success rate 
and $106M average gross profit as a single genre. Combined with Comedy 
it reaches 47.55% — the highest success rate of all combinations.

---

### Goal 2 — Customer Engagement Analysis
**Question:** Which genre is recommended based on customer engagement?

**Methodology:**
- Filtered long term users only — active 10+ days, rated 48+ movies
- Analyzed most watched genre per user
- Analyzed most liked genre per user (highest avg rating)

**Key Findings:**
- Comedy is the most watched genre among loyal users
- However users consistently rate Family and Action highest
- Action & Family combination has highest average rating of 4.40
- Family appears as most liked genre across multiple user groups

**Conclusion:** Action is recommended based on customer engagement 
as it has the highest satisfaction ratings among long term users.

---

### Goal 3 — Marketing Data Table
**Question:** What curated user data can help the marketing team personalize the platform?

**Curated Table Contains:**
- user_id, first & last rating date, active days
- total movies rated, overall average rating
- most rated genre, most liked genre

**Additional Data Marketing Should Collect:**
- Age and gender for demographic targeting
- Location for regional content preferences
- Device type for platform optimization
- Membership type for pricing strategy
- Watch time per session for engagement depth
- Subscription start and cancel dates for churn analysis

**Questions This Enables:**
- Which users are at risk of churning?
- Which genre should we recommend to each user?
- Which users are most engaged?
- What is overall platform satisfaction?

---

## Project Structure
```
Movie_Analysis_PostgreSQL/
│
├── data/
│   ├── movies_metadata.csv
│   └── ratings_small.csv
│
├── queries/
│   ├── data_preparation.sql
│   ├── views.sql
│   ├── goal_1_revenue_analysis.sql
│   ├── goal_2_customer_engagement.sql
│   └── goal_3_marketing_table.sql
│
└── README.md
```

## Key SQL Concepts Demonstrated
- **CTEs** — modular, readable query structure
- **JSON Parsing** — regexp_replace + jsonb_array_elements
- **Window Functions** — DENSE_RANK() with PARTITION BY
- **Views** — reusable query components
- **String Aggregation** — STRING_AGG for genre combinations
- **Type Casting** — ::jsonb, ::float, ::bigint, ::date
- **Unix Timestamp Conversion** — TO_TIMESTAMP
- **Conditional Logic** — CASE WHEN for profitability flags

## Author
**Nihar Karia** — Data Analyst
- 📧 niharkaria7@gmail.com
- 🔗 [LinkedIn](https://www.linkedin.com/in/niharkaria)
- 🔗 [GitHub](https://github.com/niharkaria)