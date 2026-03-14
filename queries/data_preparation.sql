-- ============================================
-- DATA PREPARATION
-- Movie Analysis with PostgreSQL
-- ============================================

-- ============================================
-- EXPLORATORY CHECKS
-- ============================================

-- Check total rows
SELECT COUNT(*) FROM movies_metadata;

-- Check duplicate movie IDs
SELECT id, COUNT(*) as count
FROM movies_metadata
GROUP BY id
HAVING COUNT(*) > 1
ORDER BY count DESC;

-- Check null values in key columns
SELECT 
    COUNT(*) FILTER (WHERE genres IS NULL) AS null_genres,
    COUNT(*) FILTER (WHERE budget IS NULL) AS null_budget,
    COUNT(*) FILTER (WHERE revenue IS NULL) AS null_revenue,
    COUNT(*) FILTER (WHERE release_date IS NULL) AS null_release_date
FROM movies_metadata;

-- ============================================
-- DATA CLEANING & PREPARATION
-- ============================================

-- Step 1: Replace single quotes with double quotes for JSON parsing
WITH temp_genres AS (
    SELECT 
        regexp_replace(genres, '''', '"', 'g') AS genres_fixed,
        id AS movie_id
    FROM movies_metadata
),
-- Step 2: Parse JSON genres into rows
genres_parsed AS (
    SELECT 
        arr.item_object->>'name' AS genre_name,
        arr.item_object->>'id' AS genre_id,
        movie_id
    FROM temp_genres,
    jsonb_array_elements(genres_fixed::jsonb) 
    WITH ORDINALITY arr(item_object, position)
),
-- Step 3: Remove known duplicate movie IDs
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
-- Step 4: Filter only 5 target genres
five_genres AS (
    SELECT * FROM genres_clean
    WHERE genre_name IN ('Family', 'Comedy', 'Crime', 'Action', 'Thriller')
),
-- Step 5: Create movies-genres relationship table
movies_genres_relationship AS (
    SELECT movie_id, genre_id, genre_name 
    FROM five_genres
),
-- Step 6: Remove zero budget and zero revenue movies
non_zero_movies AS (
    SELECT 
        id AS movie_id,
        status AS movie_status,
        revenue::float AS total_revenue,
        budget::float AS total_budget,
        revenue::float - budget::float AS gross_profit,
        runtime::float,
        date_part('year', release_date::date) AS year_movie
    FROM movies_metadata
    WHERE budget != '0' AND revenue != '0'
    AND status = 'Released'
)
-- Preview relationship table
SELECT * FROM movies_genres_relationship LIMIT 10;