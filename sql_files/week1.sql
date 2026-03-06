CREATE OR REPLACE WAREHOUSE eightweek_wh WITH WAREHOUSE_SIZE = 'MEDIUM';

CREATE OR REPLACE DATABASE dannyma_weekone;


CREATE SCHEMA dannymadiner_schema;
ALTER SESSION SET SEARCH_PATH  = dannymadiner_schema;

CREATE TABLE sales (
  customer_id VARCHAR(1),
  order_date DATE,
  product_id INTEGER
);

INSERT INTO sales
  (customer_id, order_date, product_id)
VALUES
  ('A', '2021-01-01', '1'),
  ('A', '2021-01-01', '2'),
  ('A', '2021-01-07', '2'),
  ('A', '2021-01-10', '3'),
  ('A', '2021-01-11', '3'),
  ('A', '2021-01-11', '3'),
  ('B', '2021-01-01', '2'),
  ('B', '2021-01-02', '2'),
  ('B', '2021-01-04', '1'),
  ('B', '2021-01-11', '1'),
  ('B', '2021-01-16', '3'),
  ('B', '2021-02-01', '3'),
  ('C', '2021-01-01', '3'),
  ('C', '2021-01-01', '3'),
  ('C', '2021-01-07', '3');
 

CREATE TABLE menu (
  product_id INTEGER,
  product_name VARCHAR(5),
  price INTEGER
);

INSERT INTO menu
  (product_id, product_name, price)
VALUES
  ('1', 'sushi', '10'),
  ('2', 'curry', '15'),
  ('3', 'ramen', '12');
  

CREATE TABLE members (
  customer_id VARCHAR(1),
  join_date DATE
);

INSERT INTO members
  (customer_id, join_date)
VALUES
  ('A', '2021-01-07'),
  ('B', '2021-01-09');


-- Example Query:
select * from menu
order by price ASC;

/* --------------------
   Case Study Questions
   --------------------*/

-- 1. What is the total amount each customer spent at the restaurant?


Select s.customer_id,sum(m.price) as total_amount
from sales s
join menu m 
on s.product_id = m.product_id
group by s.customer_id


-- 2. How many days has each customer visited the restaurant?

SELECT customer_id,
    COUNT(DISTINCT order_date) AS days_visited
FROM
    sales
GROUP BY
    customer_id;


-- 3. What was the first item from the menu purchased by each customer?


with ranked_orders as(select s.customer_id,m.product_name,
ROW_NUMBER() OVER (partition by s.customer_id order by s.order_date asc) as rn
from sales s
join menu m 
on s.product_id = m.product_id)

select * from ranked_orders 
where rn = 1;

-- 4. What is the most purchased item on the menu and how many times was it purchased by all customers?

select count(s.product_id) Most_ordered_count,m.product_name
from sales s
join menu m 
on s.product_id = m.product_id
group by m.product_name
order by count(s.product_id) desc limit 1;


-- 5. Which item was the most popular for each customer?


with most_cte as(select count(s.product_id) most_ordered_count,s.customer_id,m.product_name,
rank() over (partition by s.customer_id order by most_ordered_count) as rnk,
from sales s
join menu m 
on s.product_id = m.product_id
group by s.customer_id,m.product_name
order by count(s.product_id) desc)

select * from most_cte
where rnk=1;


-- 6. Which item was purchased first by the customer after they became a member?
 
 with first_cte as(select s.customer_id,s.product_id,s.order_date,mb.join_date,m.product_name,
 row_number() over (partition by s.customer_id order by s.order_date) as rn,
 from sales s 
 join members mb
 on s.customer_id = mb.customer_id
 join menu m 
 on s.product_id = m.product_id
 where s.order_date > mb.join_date)
 
 select * from first_cte
 where rn=1;
 

-- 7. Which item was purchased just before the customer became a member?

  with bef_cte as(select s.customer_id,s.product_id,s.order_date,mb.join_date,m.product_name,
 row_number() over (partition by s.customer_id order by s.order_date) as rn,
 from sales s 
 join members mb
 on s.customer_id = mb.customer_id
 join menu m 
 on s.product_id = m.product_id
 where s.order_date < mb.join_date)
 
 select * from bef_cte
 where rn=1;
 

-- 8. What is the total items and amount spent for each member before they became a member?

select s.customer_id,count(s.product_id) as total_items,sum(m.price) as total_amount
from sales s
left join menu m
on s.product_id = m.product_id
left join members mb
on s.customer_id = mb.customer_id
where s.order_date < mb.join_date
group by s.customer_id;

-- 9.  If each $1 spent equates to 10 points and sushi has a 2x points multiplier - how many points would each customer have?
select s.customer_id,
sum(CASE
        WHEN m.product_name='sushi' THEN 2*m.price*10
        ELSE m.price*10       
    END) AS points_earned
from sales s
left join menu m
on s.product_id = m.product_id
group by s.customer_id;


-- 10. In the first week after a customer joins the program (including their join date) they earn 2x points on all items, not just sushi - how many points do customer A and B have at the end of January?

select s.customer_id,
sum(case 
        when  DATEDIFF(day,mb.join_date,s.order_date) <= 7 then 2*price*10
        when m.product_name= 'sushi' then 2*price*10
        else m.price*10
    end) as points_earned
    from sales s
    join menu m 
    on s.product_id = m.product_id
    join members mb 
    on s.customer_id = mb.customer_id
    where date_trunc('month',s.order_date)='2021-01-01'
    group by s.customer_id;


--Bonus question 1: Join all the things

    CREATE OR REPLACE TABLE Joinall AS
SELECT
    s.customer_id as customer_id,
    s.order_date as order_date,
    m.product_name as product_name,
    m.price as price,
    (case 
    when mb.join_date is null then 'N'
    when s.order_date > mb.join_date then 'Y'
    else 'N'
    end) as member
from sales s
    join menu m 
    on s.product_id = m.product_id
    join members mb 
    on s.customer_id = mb.customer_id;

    select * from joinall;


--Bonus question:2 rank all things

CREATE OR REPLACE TABLE rankall AS

with cte as (
    SELECT
    s.customer_id as customer_id,
    s.order_date as order_date,
    m.product_name as product_name,
    m.price as price,
    (case 
    when mb.join_date is null then 'N'
    when s.order_date > mb.join_date then 'Y'
    else 'N'
    end) as member,
    from sales s
    join menu m 
    on s.product_id = m.product_id
    join members mb 
    on s.customer_id = mb.customer_id)

select *,
(case
    when member='N' then null
    when order_date < mb.join_date then null
    else rank() over (partition by customer_id order by order_date) 
    end) as ranking
from cte;