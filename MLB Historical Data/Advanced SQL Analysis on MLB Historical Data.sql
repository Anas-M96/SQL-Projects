
--  SCHOOL ANALYSIS

--  View the schools and school details tables
SELECT * FROM schools;
SELECT * FROM school_details;

--  In each decade, how many schools were there that produced players?
SELECT   FLOOR(yearID / 10) * 10 AS decade, COUNT(DISTINCT schoolID) AS num_schools
FROM     schools
GROUP BY FLOOR(yearID / 10) * 10
ORDER BY decade;

-- What are the names of the top 5 schools that produced the most players?
SELECT   TOP 5 sd.name_full, COUNT(DISTINCT s.playerID) AS num_players
FROM     schools s LEFT JOIN school_details sd
         ON s.schoolID = sd.schoolID
GROUP BY sd.name_full
ORDER BY num_players DESC;

--  For each decade, what were the names of the top 3 schools that produced the most players?
WITH ds AS (
    SELECT   FLOOR(s.yearID / 10) * 10 AS decade, sd.name_full, COUNT(DISTINCT s.playerID) AS num_players
    FROM     schools s LEFT JOIN school_details sd
             ON s.schoolID = sd.schoolID
    GROUP BY FLOOR(s.yearID / 10) * 10, sd.name_full
),
rn AS (
    SELECT   decade, name_full, num_players,
             ROW_NUMBER() OVER (PARTITION BY decade ORDER BY num_players DESC) AS row_num
    FROM     ds
)
SELECT   decade, name_full, num_players
FROM     rn
WHERE    row_num <= 3
ORDER BY decade DESC, row_num;

-- SALARY ANALYSIS

--  View the salaries table
SELECT * FROM salaries;

--   Return the top 20% of teams in terms of average annual spending
WITH ts AS (
    SELECT   teamID, yearID, SUM(salary) AS total_spend
    FROM     salaries
    GROUP BY teamID, yearID
),
sp AS (
    SELECT   teamID, AVG(total_spend) AS avg_spend,
             NTILE(5) OVER (ORDER BY AVG(total_spend) DESC) AS spend_pct
    FROM     ts
    GROUP BY teamID
)
SELECT   teamID, ROUND(avg_spend / 1000000, 1) AS avg_spend_millions
FROM     sp
WHERE    spend_pct = 1;

--  For each team, show the cumulative sum of spending over the years
WITH ts AS (
    SELECT   teamID, yearID, SUM(salary) AS total_spend
    FROM     salaries
    GROUP BY teamID, yearID
)
SELECT   teamID, yearID,
         ROUND(SUM(total_spend) OVER (PARTITION BY teamID ORDER BY yearID) / 1000000, 1)
             AS cumulative_sum_millions
FROM     ts;

--  Return the first year that each team's cumulative spending surpassed 1 billion
WITH ts AS (
    SELECT   teamID, yearID, SUM(salary) AS total_spend
    FROM     salaries
    GROUP BY teamID, yearID
),
cs AS (
    SELECT   teamID, yearID,
             SUM(total_spend) OVER (PARTITION BY teamID ORDER BY yearID) AS cumulative_sum
    FROM     ts
),
rn AS (
    SELECT   teamID, yearID, cumulative_sum,
             ROW_NUMBER() OVER (PARTITION BY teamID ORDER BY cumulative_sum) AS rn
    FROM     cs
    WHERE    cumulative_sum > 1000000000
)
SELECT   teamID, yearID, ROUND(CAST(cumulative_sum AS FLOAT) / 1000000000, 2) AS cumulative_sum_billions
FROM     rn
WHERE    rn = 1;

--  PLAYER CAREER ANALYSIS

--  View the players table and find the number of players in the table
SELECT * FROM players;
SELECT COUNT(*) FROM players;

--  For each player, calculate their age at debut, last game, and career length
SELECT   nameGiven,
         DATEDIFF(YEAR,
             CAST(CAST(birthYear AS VARCHAR) + '-' + CAST(birthMonth AS VARCHAR) + '-' + CAST(birthDay AS VARCHAR) AS DATE),
             debut) AS starting_age,
         DATEDIFF(YEAR,
             CAST(CAST(birthYear AS VARCHAR) + '-' + CAST(birthMonth AS VARCHAR) + '-' + CAST(birthDay AS VARCHAR) AS DATE),
             finalGame) AS ending_age,
         DATEDIFF(YEAR, debut, finalGame) AS career_length
FROM     players
ORDER BY career_length DESC;

--  What team did each player play on for their starting and ending years?
SELECT   p.nameGiven,
         s.yearID AS starting_year, s.teamID AS starting_team,
         e.yearID AS ending_year, e.teamID AS ending_team
FROM     players p INNER JOIN salaries s
                              ON p.playerID = s.playerID
                              AND YEAR(p.debut) = s.yearID
                   INNER JOIN salaries e
                              ON p.playerID = e.playerID
                              AND YEAR(p.finalGame) = e.yearID;

--  How many players started and ended on the same team and also played for over a decade?
SELECT   p.nameGiven,
         s.yearID AS starting_year, s.teamID AS starting_team,
         e.yearID AS ending_year, e.teamID AS ending_team
FROM     players p INNER JOIN salaries s
                              ON p.playerID = s.playerID
                              AND YEAR(p.debut) = s.yearID
                   INNER JOIN salaries e
                              ON p.playerID = e.playerID
                              AND YEAR(p.finalGame) = e.yearID
WHERE    s.teamID = e.teamID AND e.yearID - s.yearID > 10;

-- PLAYER COMPARISON ANALYSIS

--  View the players table
SELECT * FROM players;

-- Which players have the same birthday?
WITH bn AS (
    SELECT   CAST(CAST(birthYear AS VARCHAR) + '-' + CAST(birthMonth AS VARCHAR) + '-' + CAST(birthDay AS VARCHAR) AS DATE) AS birthdate,
             nameGiven
    FROM     players
)
SELECT   birthdate,
         STRING_AGG(nameGiven, ', ') WITHIN GROUP (ORDER BY nameGiven) AS players
FROM     bn
WHERE    YEAR(birthdate) BETWEEN 1980 AND 1990
GROUP BY birthdate
ORDER BY birthdate;

--  Summary table - percent of players that bat right, left, and both per team
-- Simple version:
SELECT   s.teamID,
         ROUND(SUM(CASE WHEN p.bats = 'R' THEN 1.0 ELSE 0 END) / COUNT(s.playerID) * 100, 1) AS bats_right,
         ROUND(SUM(CASE WHEN p.bats = 'L' THEN 1.0 ELSE 0 END) / COUNT(s.playerID) * 100, 1) AS bats_left,
         ROUND(SUM(CASE WHEN p.bats = 'B' THEN 1.0 ELSE 0 END) / COUNT(s.playerID) * 100, 1) AS bats_both
FROM     salaries s LEFT JOIN players p
         ON s.playerID = p.playerID
GROUP BY s.teamID;

-- More accurate version (removes duplicate playerID-teamID combos):
WITH up AS (
    SELECT DISTINCT s.teamID, s.playerID, p.bats
    FROM salaries s LEFT JOIN players p
    ON s.playerID = p.playerID
)
SELECT   teamID,
         ROUND(SUM(CASE WHEN bats = 'R' THEN 1.0 ELSE 0 END) / COUNT(playerID) * 100, 1) AS bats_right,
         ROUND(SUM(CASE WHEN bats = 'L' THEN 1.0 ELSE 0 END) / COUNT(playerID) * 100, 1) AS bats_left,
         ROUND(SUM(CASE WHEN bats = 'B' THEN 1.0 ELSE 0 END) / COUNT(playerID) * 100, 1) AS bats_both
FROM     up
GROUP BY teamID;

-- : Average height and weight at debut per decade with decade-over-decade difference
WITH hw AS (
    SELECT   FLOOR(YEAR(debut) / 10) * 10 AS decade,
             AVG(CAST(height AS FLOAT)) AS avg_height,
             AVG(CAST(weight AS FLOAT)) AS avg_weight
    FROM     players
    GROUP BY FLOOR(YEAR(debut) / 10) * 10
)
SELECT   decade,
         avg_height - LAG(avg_height) OVER (ORDER BY decade) AS height_diff,
         avg_weight - LAG(avg_weight) OVER (ORDER BY decade) AS weight_diff
FROM     hw
WHERE    decade IS NOT NULL;
