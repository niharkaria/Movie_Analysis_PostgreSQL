-- ============================================
-- GOAL 2: CUSTOMER ENGAGEMENT ANALYSIS
-- Movie Analysis with PostgreSQL
-- Which genre is recommended based on customer engagement?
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
-- STEP 1: FIND LONG TERM USERS
-- ============================================

-- Convert unix timestamp to date and calculate active days
user_activity AS (
    SELECT 
        user_id,
        MAX(TO_TIMESTAMP(timestamp::bigint)::date) AS last_rating_date,
        MIN(TO_TIMESTAMP(timestamp::bigint)::date) AS first_rating_date,
        MAX(TO_TIMESTAMP(timestamp::bigint)::date) - 
        MIN(TO_TIMESTAMP(timestamp::bigint)::date) AS active_days
    FROM movielens_ratings
    GROUP BY user_id
),

-- Filter long term users
long_term_users AS (
    SELECT 
        ua.user_id,
        ua.active_days,
        COUNT(mr.movie_id) AS total_movies_rated
    FROM user_activity ua
    JOIN movielens_ratings mr ON mr.user_id = ua.user_id
    WHERE ua.active_days > 10
    GROUP BY ua.user_id, ua.active_days
    HAVING COUNT(mr.movie_id) > 48
),

-- ============================================
-- STEP 2: GET RATINGS FOR LONG TERM USERS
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

-- ============================================
-- STEP 3: MOST RATED GENRE PER USER
-- ============================================

genre_rating_counts AS (
    SELECT 
        user_id,
        genre_name,
        COUNT(genre_name) AS rating_count
    FROM user_genre_ratings
    GROUP BY user_id, genre_name
),

most_rated_genre AS (
    SELECT user_id, genre_name, rating_count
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
    SELECT user_id, genre_name, avg_rating
    FROM (
        SELECT *,
        DENSE_RANK() OVER(PARTITION BY user_id ORDER BY avg_rating DESC) AS rank
        FROM genre_avg_ratings
    ) ranked
    WHERE rank = 1
),

-- ============================================
-- STEP 5: COMBINE MOST RATED AND MOST LIKED
-- ============================================

combined_user_preferences AS (
    SELECT 
        mr.user_id,
        mr.genre_name AS most_rated_genre,
        ml.genre_name AS most_liked_genre,
        ml.avg_rating
    FROM most_rated_genre mr
    JOIN most_liked_genre ml ON mr.user_id = ml.user_id
)

-- Final summary
SELECT 
    most_rated_genre,
    most_liked_genre,
    COUNT(*) AS user_count,
    ROUND(AVG(avg_rating)::numeric, 2) AS avg_rating
FROM combined_user_preferences
GROUP BY most_rated_genre, most_liked_genre
ORDER BY user_count DESC
LIMIT 15;

/*
============================================
GOAL 2 FINDINGS
============================================
- Comedy is most watched genre by long term users
- However users rate Family and Action highest
- Action&Family has highest avg rating of 4.40
- Family appears as most liked across multiple user groups

CONCLUSION: Action is recommended based on customer 
engagement as it has highest satisfaction ratings
among long term users
============================================
*/