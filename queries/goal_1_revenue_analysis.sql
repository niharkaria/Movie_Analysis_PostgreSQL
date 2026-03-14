-- ============================================
-- GOAL 1: REVENUE ANALYSIS
-- Movie Analysis with PostgreSQL
-- Which genre has highest probability of success based on revenue?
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
),

-- ============================================
-- SINGLE GENRE ANALYSIS
-- ============================================

-- Find movies with only ONE of our 5 genres
single_genre_movies AS (
    SELECT movie_id, COUNT(genre_id) AS genre_count
    FROM movies_genres_relationship
    GROUP BY movie_id
    HAVING COUNT(genre_id) = 1
),

-- Join with non_zero_movies to get financial data
single_genre_analysis AS (
    SELECT 
        m.movie_id,
        mgr.genre_name,
        nzm.total_revenue,
        nzm.total_budget,
        nzm.gross_profit,
        nzm.year_movie,
        CASE 
            WHEN year_movie BETWEEN 1960 AND 1969 THEN '1960s'
            WHEN year_movie BETWEEN 1970 AND 1979 THEN '1970s'
            WHEN year_movie BETWEEN 1980 AND 1989 THEN '1980s'
            WHEN year_movie BETWEEN 1990 AND 1999 THEN '1990s'
            WHEN year_movie BETWEEN 2000 AND 2009 THEN '2000s'
            WHEN year_movie BETWEEN 2010 AND 2020 THEN '2010s'
            ELSE 'out_of_range'
        END AS decade_group,
        CASE 
            WHEN nzm.gross_profit > (nzm.total_revenue * 0.50) THEN 1 
            ELSE 0 
        END AS is_profitable
    FROM single_genre_movies m
    JOIN movies_genres_relationship mgr ON m.movie_id = mgr.movie_id
    JOIN non_zero_movies nzm ON nzm.movie_id = m.movie_id
),

-- ============================================
-- SINGLE GENRE SUMMARY BY GENRE
-- ============================================
single_genre_summary AS (
    SELECT 
        genre_name,
        COUNT(*) AS total_movies,
        SUM(is_profitable) AS profitable_movies,
        ROUND((SUM(is_profitable)::numeric / COUNT(*)::numeric * 100), 2) AS profitable_percentage,
        ROUND(AVG(gross_profit)::numeric, 2) AS avg_gross_profit,
        ROUND(SUM(total_revenue)::numeric, 2) AS total_revenue
    FROM single_genre_analysis
    GROUP BY genre_name
)

SELECT * FROM single_genre_summary
ORDER BY profitable_percentage DESC;

/*
============================================
SINGLE GENRE FINDINGS
============================================
Family  - 40.22% success rate - Avg profit $106M - HIGHEST
Action  - 32.94% success rate - Avg profit $80M
Comedy  - 32.91% success rate - Avg profit $22M
Crime   - 31.60% success rate - Avg profit $14M
Thriller- 28.70% success rate - Avg profit $20M - LOWEST

CONCLUSION: Family genre has highest probability of success
with 40.22% profitable rate and highest average profit of $106M
============================================
*/


-- ============================================
-- MULTIPLE GENRE ANALYSIS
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
),

-- Find movies with exactly 2 of our 5 genres
multiple_genre_movies AS (
    SELECT movie_id, COUNT(genre_id) AS genre_count
    FROM movies_genres_relationship
    GROUP BY movie_id
    HAVING COUNT(genre_id) = 2
),

-- Get genre names for those movies
multiple_genre_join AS (
    SELECT 
        mgr.movie_id,
        mgr.genre_name
    FROM movies_genres_relationship mgr
    JOIN multiple_genre_movies mm ON mm.movie_id = mgr.movie_id
),

-- Combine two genres into one label like "Action&Thriller"
genre_list AS (
    SELECT 
        movie_id,
        STRING_AGG(genre_name, '&' ORDER BY genre_name) AS genre_combo
    FROM multiple_genre_join
    GROUP BY movie_id
),

-- Join with financial data
multiple_genre_analysis AS (
    SELECT 
        gl.movie_id,
        gl.genre_combo,
        nzm.total_revenue,
        nzm.total_budget,
        nzm.gross_profit,
        nzm.year_movie,
        CASE 
            WHEN year_movie BETWEEN 1960 AND 1969 THEN '1960s'
            WHEN year_movie BETWEEN 1970 AND 1979 THEN '1970s'
            WHEN year_movie BETWEEN 1980 AND 1989 THEN '1980s'
            WHEN year_movie BETWEEN 1990 AND 1999 THEN '1990s'
            WHEN year_movie BETWEEN 2000 AND 2009 THEN '2000s'
            WHEN year_movie BETWEEN 2010 AND 2020 THEN '2010s'
            ELSE 'out_of_range'
        END AS decade_group,
        CASE 
            WHEN nzm.gross_profit > (nzm.total_revenue * 0.50) THEN 1 
            ELSE 0 
        END AS is_profitable
    FROM genre_list gl
    JOIN non_zero_movies nzm ON nzm.movie_id = gl.movie_id
)

-- Summary by genre combination
SELECT 
    genre_combo,
    COUNT(*) AS total_movies,
    SUM(is_profitable) AS profitable_movies,
    ROUND((SUM(is_profitable)::numeric / COUNT(*)::numeric * 100), 2) AS profitable_percentage,
    ROUND(AVG(gross_profit)::numeric, 2) AS avg_gross_profit,
    ROUND(SUM(total_revenue)::numeric, 2) AS total_revenue
FROM multiple_genre_analysis
GROUP BY genre_combo
ORDER BY profitable_percentage DESC;

/*
============================================
MULTIPLE GENRE FINDINGS
============================================
Comedy&Family   - 47.55% success rate - Avg profit $97M  - HIGHEST
Comedy&Crime    - 37.70% success rate - Avg profit $28M
Action&Thriller - 37.01% success rate - Avg profit $56M
Comedy&Thriller - 29.09% success rate - NEGATIVE avg profit ⚠️

OVERALL GOAL 1 CONCLUSION:
Family is the recommended genre overall.
- Single genre: 40.22% success rate, $106M avg profit
- Combined with Comedy: 47.55% success rate
============================================
*/