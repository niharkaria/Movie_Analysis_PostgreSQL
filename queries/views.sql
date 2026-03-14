-- ============================================
-- VIEWS
-- Movie Analysis with PostgreSQL
-- Reusable views for data preparation
-- ============================================

-- View 1: Movies Genres Relationship
-- Parses JSON genres, removes duplicates, filters 5 target genres
CREATE VIEW movies_genres_view AS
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
)
SELECT * FROM genres_clean
WHERE genre_name IN ('Family', 'Comedy', 'Crime', 'Action', 'Thriller');

-- ============================================

-- View 2: Non Zero Movies
-- Filters released movies with valid budget and revenue
-- Calculates gross profit and decade group
CREATE VIEW non_zero_movies_view AS
SELECT 
    id AS movie_id,
    title,
    status AS movie_status,
    revenue::float AS total_revenue,
    budget::float AS total_budget,
    revenue::float - budget::float AS gross_profit,
    runtime::float,
    date_part('year', release_date::date) AS year_movie,
    CASE 
        WHEN date_part('year', release_date::date) BETWEEN 1960 AND 1969 THEN '1960s'
        WHEN date_part('year', release_date::date) BETWEEN 1970 AND 1979 THEN '1970s'
        WHEN date_part('year', release_date::date) BETWEEN 1980 AND 1989 THEN '1980s'
        WHEN date_part('year', release_date::date) BETWEEN 1990 AND 1999 THEN '1990s'
        WHEN date_part('year', release_date::date) BETWEEN 2000 AND 2009 THEN '2000s'
        WHEN date_part('year', release_date::date) BETWEEN 2010 AND 2020 THEN '2010s'
        ELSE 'out_of_range'
    END AS decade_group,
    CASE 
        WHEN (revenue::float - budget::float) > (revenue::float * 0.50) THEN 1 
        ELSE 0 
    END AS is_profitable
FROM movies_metadata
WHERE budget != '0' AND revenue != '0'
AND status = 'Released';

-- ============================================

-- View 3: Long Term Users
-- Filters users active more than 10 days
-- and rated more than 48 movies
CREATE VIEW long_term_users_view AS
WITH user_activity AS (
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
)
SELECT * FROM user_activity
WHERE active_days > 10
AND total_movies_rated > 48;