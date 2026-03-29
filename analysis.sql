-- 1) Total Cost by Diagnosis
SELECT diagnosis, SUM(cost) AS total_cost
FROM claims_data
GROUP BY diagnosis
ORDER BY total_cost DESC;

-- 2) PMPM-like (per member over period)
SELECT member_id,
       SUM(cost) AS total_member_cost,
       COUNT(*) AS claims_count,
       ROUND(SUM(cost) * 1.0 / COUNT(*), 2) AS avg_cost_per_claim
FROM claims_data
GROUP BY member_id
ORDER BY total_member_cost DESC
LIMIT 20;

-- 3) Cost by Region and Month
SELECT region,
       strftime('%Y-%m', date) AS month,
       SUM(cost) AS total_cost
FROM claims_data
GROUP BY region, month
ORDER BY month, total_cost DESC;

-- 4) Top Providers by Cost and Volume
SELECT provider,
       COUNT(*) AS claim_volume,
       SUM(cost) AS total_cost,
       ROUND(AVG(cost),2) AS avg_cost
FROM claims_data
GROUP BY provider
ORDER BY total_cost DESC;

-- 5) High-Cost Members (Top 1%)
WITH member_costs AS (
  SELECT member_id, SUM(cost) AS total_cost
  FROM claims_data
  GROUP BY member_id
),
threshold AS (
  SELECT percentile_cont(0.99) WITHIN GROUP (ORDER BY total_cost) AS p99
  FROM member_costs
)
SELECT m.*
FROM member_costs m, threshold t
WHERE m.total_cost >= t.p99
ORDER BY m.total_cost DESC;

-- 6) Readmission proxy (same member, same diagnosis within 30 days)
SELECT a.member_id, a.diagnosis, COUNT(*) AS readmit_events
FROM claims_data a
JOIN claims_data b
  ON a.member_id = b.member_id
 AND a.diagnosis = b.diagnosis
 AND julianday(b.date) - julianday(a.date) BETWEEN 1 AND 30
GROUP BY a.member_id, a.diagnosis
HAVING COUNT(*) > 1
ORDER BY readmit_events DESC;

-- 7) Provider Efficiency (cost per claim vs overall avg)
WITH overall AS (
  SELECT AVG(cost) AS avg_cost FROM claims_data
)
SELECT c.provider,
       AVG(c.cost) AS provider_avg_cost,
       o.avg_cost AS overall_avg_cost,
       ROUND(AVG(c.cost) - o.avg_cost,2) AS delta_vs_overall
FROM claims_data c, overall o
GROUP BY c.provider, o.avg_cost
ORDER BY delta_vs_overall DESC;

-- 8) Diagnosis Mix by Region (share)
SELECT region, diagnosis,
       SUM(cost) AS total_cost,
       ROUND(SUM(cost) * 1.0 / SUM(SUM(cost)) OVER (PARTITION BY region), 4) AS share_of_region
FROM claims_data
GROUP BY region, diagnosis
ORDER BY region, share_of_region DESC;

-- 9) Monthly Trend (all)
SELECT strftime('%Y-%m', date) AS month,
       SUM(cost) AS total_cost,
       COUNT(*) AS claims
FROM claims_data
GROUP BY month
ORDER BY month;

-- 10) Outliers (z-score > 3)
WITH stats AS (
  SELECT AVG(cost) AS mu, 
         (AVG(cost*cost) - AVG(cost)*AVG(cost)) AS var
  FROM claims_data
),
scored AS (
  SELECT c.*, (c.cost - s.mu) / CASE WHEN s.var=0 THEN 1 ELSE sqrt(s.var) END AS z
  FROM claims_data c, stats s
)
SELECT *
FROM scored
WHERE ABS(z) >= 3
ORDER BY ABS(z) DESC;
