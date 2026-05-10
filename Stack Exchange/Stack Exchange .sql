use data_analysis_stack_exchange_movies

select * from INFORMATION_SCHEMA.TABLES

select * from INFORMATION_SCHEMA.COLUMNS

--1 How many post were made each year ?
select count(*) as'Number of posts' ,year( CreationDate)as'Creation year'
from posts
group by year(CreationDate)

--2 How many votes were made in each day of the week (Sunday, Monday, Tuesday, etc.) ?
select count(*) as'Number of Votes' ,format(CreationDate,'ddddd')as'Day of the Week'
from Votes
group by format(CreationDate,'ddddd')

SELECT COUNT(*) AS 'Number of votes',  DATENAME(WEEKDAY, CreationDate) AS 'Day of the Week'
FROM votes 
GROUP BY DATENAME(WEEKDAY, CreationDate)


--3 List all comments created on September 19th, 2012

select *
from Comments
where convert(date,CreationDate)='2012-12-19'

SELECT text
FROM comments 
WHERE CAST(creationDate AS DATE) = '2012-12-19'


--4 List all users under the age of 33, living in London
SELECT LOCATION
FROM Users

select *
from Users
where Age<33 AND Location LIKE '%London%'



--5 Display the number of votes for each post title
select count(*) as'Number of votes',P.Title
from Votes V inner join posts p
on v.PostId=p.Id
group by p.Title
order by 1 desc


--6 Display posts with comments created by users living in the same location as the post creator

select P.Id AS 'post id',
       P.Title AS 'post title',
	   p.OwnerUserID AS 'created by user',
	   UP.Id AS 'user id', 
	   up.DisplayName AS 'creator user name',
	   up.location AS 'creator location',
	   c.UserId AS 'commentor id', 
	   uc.DisplayName AS 'commentor user name',
	   uc.location AS 'commentor location'
from posts p inner join Users UP
on p.OwnerUserId=UP.Id
inner join Comments c
ON c.PostId=p.Id
inner join Users UC
ON C.UserId=UC.Id

WHERE UP.Location=UC.LOCATION



--7 How many users have never voted ?
SELECT count(Distinct U.Id )
FROM Users U LEFT join Votes V
ON U.Id=V.UserId
WHERE V.Id IS NULL

//*
WITH "VOTE-CTE" AS  
	(
	SELECT id FROM users
	EXCEPT 
	SELECT userID FROM votes  
	)
SELECT COUNT(*)
FROM "VOTE-CTE"*/ 



--8 Display all posts having the highest amount of comments


select top(10) *
from(
   select count(*)as 'Highest Comments',Title,p.Id 
			from posts P inner join Comments c
			on P.Id=C.PostId
group by Title, p.Id) asnew
order by [Highest Comments] desc

/*WITH "TOP-COMMENT-POSTS"
AS
	(
	SELECT	pst.Title, 
			COUNT(*) AS 'number_of_comments' , 
			DENSE_RANK() OVER (ORDER BY COUNT(*) DESC) AS 'comment_count_ranking'
	FROM posts pst JOIN comments cmt
	ON   pst.id = cmt.postid
	GROUP BY pst.Title
	)
SELECT Title 
FROM "TOP-COMMENT-POSTS"
WHERE comment_count_ranking = 1*/


--9 For each post, how many votes are coming from users living in Canada ? What’s their percentage of the total number of votes

select PostId,count(*) as 'Number of vote' ,s
from Votes v inner join Users U
on v.UserId=u.Id
where Location like '%Canada%'
group by PostId




--10 How many hours in average, it takes to the first comment to be posted after a creation of a new post

;WITH "COMMENTS-TIMING-CTE"
AS 
	(
	SELECT  pst.id AS 'post_id',
			pst.Title AS 'post_title',
			pst.creationDate AS 'post_creation_date',
			cmt.creationDate AS 'comment_creation_date',
			DENSE_RANK() OVER (PARTITION BY pst.id ORDER BY cmt.creationDate) AS 'comment_rank'
	FROM posts pst JOIN comments cmt 
	ON   pst.Id = cmt.postID
	)
SELECT AVG(DATEDIFF(HOUR, post_creation_date, comment_creation_date)) AS 'avg_num_of_hours'
FROM "COMMENTS-TIMING-CTE"
WHERE comment_rank = 1



--11 Whats the most common post tag ?

WITH "CTE-TAGS-SEP" (Tags) AS
(
	SELECT CAST(Tags AS VARCHAR(MAX)) 
	FROM Posts
	UNION ALL
	SELECT STUFF(Tags, 1, CHARINDEX('><' , Tags), '') 
	FROM "CTE-TAGS-SEP"
	WHERE Tags  LIKE '%><%'
), "CTE-TAGS-COUNTER" AS 
(   
	SELECT CASE WHEN Tags LIKE '%><%' THEN LEFT(Tags, CHARINDEX('><' , Tags)) 
	            ELSE Tags 
			END AS 'Tags'
	FROM "CTE-TAGS-SEP"
)
SELECT TOP 1 COUNT(*), Tags
FROM "CTE-TAGS-COUNTER"
GROUP BY Tags 
ORDER BY COUNT(*) DESC



--12 Create a pivot table displaying how many posts were created for each year (Y axis) and each month (X axis)
 
 SELECT *   
FROM (  
	SELECT YEAR(CreationDate) AS 'Year', DATENAME(MONTH,CreationDate) AS 'Month', id 
	FROM posts
  ) AS S  
PIVOT   
     (   
    COUNT(id) 
    FOR  [Month] IN ([January], [February], [March], [April], [May], [June], [July], [August], [September], [October], [November], [December]) 
   ) AS PVT
ORDER BY [Year]
