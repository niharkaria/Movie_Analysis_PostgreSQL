-- ============================================
-- GOAL 3: MARKETING DATA TABLE
-- Movie Analysis with PostgreSQL
-- Build curated user data to enable personalization
-- ============================================

WITH temp_genres AS (
    SELECT 
        regexp_replace(genres, '''', '"', 'g') AS genres_fixed,
        id AS movie_id
    FROM movies_metadata
),
genres_parsed AS (
    SELECT 
        arr.item_object->>'name' AS genre_name,
        arr.item_object->>'id' AS genre_id,
        movie_id
    FROM temp_genres,
    jsonb_array_elements(genres_fixed::jsonb) 
    WITH ORDINALITY arr(item_object, position)
),
genres_clean AS (
    SELECT * FROM genres_parsed
    WHERE movie_id NOT IN (
        '99080', '109962', '77221', '159849', '23305', 
        '14788', '4912', '15028', '97995', '13209', 
        '5511', '265189', '10991', '110428', '12600', 
        '105045', '119916', '25541', '84198', '18440', 
        '11115', '69234', '168538', '141971', '152795', 
        '42495', '22649', '132641', '298721')
),
five_genres AS (
    SELECT * FROM genres_clean
    WHERE genre_name IN ('Family', 'Comedy', 'Crime', 'Action', 'Thriller')
),
movies_genres_relationship AS (
    SELECT movie_id, genre_id, genre_name 
    FROM five_genres
),

-- ============================================
-- STEP 1: USER ACTIVITY METRICS
-- ============================================

user_activity AS (
    SELECT 
        user_id,
        MAX(TO_TIMESTAMP(timestamp::bigint)::date) AS last_rating_date,
        MIN(TO_TIMESTAMP(timestamp::bigint)::date) AS first_rating_date,
        MAX(TO_TIMESTAMP(timestamp::bigint)::date) - 
        MIN(TO_TIMESTAMP(timestamp::bigint)::date) AS active_days,
        COUNT(movie_id) AS total_movies_rated,
        ROUND(AVG(rating)::numeric, 2) AS overall_avg_rating
    FROM movielens_ratings
    GROUP BY user_id
),

-- ============================================
-- STEP 2: LONG TERM USERS
-- ============================================

long_term_users AS (
    SELECT 
        ua.user_id,
        ua.active_days,
        ua.total_movies_rated,
        ua.overall_avg_rating,
        ua.first_rating_date,
        ua.last_rating_date
    FROM user_activity ua
    WHERE ua.active_days > 10
    AND ua.total_movies_rated > 48
),

-- ============================================
-- STEP 3: MOST RATED GENRE PER USER
-- ============================================

user_genre_ratings AS (
    SELECT 
        mr.user_id,
        mr.movie_id,
        mr.rating,
        mgr.genre_name
    FROM movielens_ratings mr
    JOIN long_term_users ltu ON ltu.user_id = mr.user_id
    JOIN movies_genres_relationship mgr ON mgr.movie_id = mr.movie_id::text
),
genre_rating_counts AS (
    SELECT 
        user_id,
        genre_name,
        COUNT(genre_name) AS rating_count
    FROM user_genre_ratings
    GROUP BY user_id, genre_name
),
most_rated_genre AS (
    SELECT user_id, genre_name AS most_rated_genre
    FROM (
        SELECT *,
        DENSE_RANK() OVER(PARTITION BY user_id ORDER BY rating_count DESC) AS rank
        FROM genre_rating_counts
    ) ranked
    WHERE rank = 1
),

-- ============================================
-- STEP 4: MOST LIKED GENRE PER USER
-- ============================================

genre_avg_ratings AS (
    SELECT 
        user_id,
        genre_name,
        ROUND(AVG(rating)::numeric, 2) AS avg_rating
    FROM user_genre_ratings
    GROUP BY user_id, genre_name
),
most_liked_genre AS (
    SELECT user_id, genre_name AS most_liked_genre, avg_rating
    FROM (
        SELECT *,
        DENSE_RANK() OVER(PARTITION BY user_id ORDER BY avg_rating DESC) AS rank
        FROM genre_avg_ratings
    ) ranked
    WHERE rank = 1
),

-- ============================================
-- STEP 5: FINAL MARKETING TABLE
-- ============================================

marketing_table AS (
    SELECT 
        ltu.user_id,
        ltu.first_rating_date,
        ltu.last_rating_date,
        ltu.active_days,
        ltu.total_movies_rated,
        ltu.overall_avg_rating,
        mr.most_rated_genre,
        ml.most_liked_genre,
        ml.avg_rating AS most_liked_genre_avg_rating
    FROM long_term_users ltu
    JOIN most_rated_genre mr ON mr.user_id = ltu.user_id
    JOIN most_liked_genre ml ON ml.user_id = ltu.user_id
)

SELECT * FROM marketing_table
ORDER BY total_movies_rated DESC;

/*
============================================
GOAL 3 FINDINGS
============================================
CURATED USER TABLE CONTAINS:
- user_id: unique user identifier
- first_rating_date: when user joined/first rated
- last_rating_date: most recent activity
- active_days: how long they have been a customer
- total_movies_rated: engagement level
- overall_avg_rating: general satisfaction score
- most_rated_genre: genre they engage with most
- most_liked_genre: genre they enjoy most
- most_liked_genre_avg_rating: satisfaction score

ADDITIONAL DATA MARKETING SHOULD COLLECT:
- Age and gender for demographic targeting
- Location for regional content preferences
- Device type for platform optimization
- Membership type for pricing strategy
- Watch time per session for engagement depth
- Movies added to watchlist but not watched
- Subscription start and cancel dates for churn analysis

QUESTIONS THIS TABLE CAN ANSWER:
- Which users are at risk of churning? (low active_days recently)
- Which genre should we recommend to each user?
- Which users are most engaged? (high total_movies_rated)
- What is overall platform satisfaction? (overall_avg_rating)
============================================
*/