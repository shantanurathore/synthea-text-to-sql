 SELECT current_database();
 
 select  * from synthea_raw.allergies where stop is not null;
 
 select * from  synthea_raw.patients p limit 1000;
 
 -- Patient Data check
 
 SELECT 
  COUNT(*) FILTER (WHERE deathdate IS NOT NULL) AS deceased,
  COUNT(*) FILTER (WHERE deathdate IS NULL) AS living,
  MIN(birthdate) AS earliest_birth,
  MAX(birthdate) AS latest_birth
FROM synthea_raw.patients;

/*
Observations:
- Latest birth seems very recent however, I believe this is not ENT specific data but rather general data
- 1077 Dead , 10000 Living

*/

-- Encounter data

SELECT * FROM synthea_raw.encounters LIMIT 1;
-- Then for that encounter ID, count what hangs off it

--Patient
select * from synthea_raw.patients p  where p.id = '288427c5-ee03-f47e-6872-def5772f427c';

--Organization
select * from synthea_raw.organizations o where o.id = 'f8375abc-5f39-3993-a1aa-86497534b527';

--Provider
select * from synthea_raw.providers p where p.id = '70b074ab-2af6-3ce2-b4dc-4046d86241f8';

--Payer
select * from synthea_raw.payers p where p.id ='734afbd6-4794-363b-9bc0-6a3981533ed5';


--Provider columns
-- What provider columns exist on encounters?
SELECT column_name 
FROM information_schema.columns 
WHERE table_schema = 'synthea_raw' AND table_name = 'encounters';


--CPT codes and descriptions
SELECT 'conditions' AS tbl, COUNT(DISTINCT code) AS distinct_codes, COUNT(DISTINCT description) AS distinct_descriptions FROM synthea_raw.conditions
UNION ALL SELECT 'procedures', COUNT(DISTINCT code), COUNT(DISTINCT description) FROM synthea_raw.procedures
UNION ALL SELECT 'medications', COUNT(DISTINCT code), COUNT(DISTINCT description) FROM synthea_raw.medications
UNION ALL SELECT 'observations', COUNT(DISTINCT code), COUNT(DISTINCT description) FROM synthea_raw.observations;

-- transactions sanity
SELECT 
 AVG(outstanding1) AS avg_claim,
  MIN(outstanding1) AS min_claim,
  MAX(outstanding1) AS max_claim,
  PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY outstanding1) AS median_claim
FROM synthea_raw.claims;




SELECT column_name 
FROM information_schema.columns 
WHERE table_schema = 'synthea_raw' AND table_name = 'patients'
ORDER BY ordinal_position;

-- All columns in all tables

SELECT column_name, table_name  
FROM information_schema.columns 
WHERE table_schema = 'synthea_raw' --AND table_name = 'patients'
ORDER BY table_name, ordinal_position;

-- How many patients are dead or alive in the whole data set
SELECT 
  COUNT(*) FILTER (WHERE deathdate IS NULL OR deathdate = '') AS alive,
  COUNT(*) FILTER (WHERE deathdate IS NOT NULL AND deathdate <> '') AS deceased,
  COUNT(*) AS total
FROM synthea_raw.patients;


select * 
from synthea_raw.patients p  where deathdate is not null
order by deathdate;

-- Procedures happening after death date.
-- Data Quality Issue
-- 33 rows

with deadpatients as(
select * 
from synthea_raw.patients p  where deathdate is not null
)
select 
p2.id,
p2.deathdate ,
p.*
from synthea_raw."procedures" p 
join deadpatients p2 on p.patient = p2.id and DATE(p."start") >DATE(p2.deathdate)


-- Sample post death encounters
SELECT 
  p.id AS patient_id,
  p.deathdate,
  e.id AS encounter_id,
  e.start::date AS encounter_start,
  (e.start::date - p.deathdate::date) AS days_after_death,
  e.encounterclass,
  e.description
FROM synthea_raw.patients p
JOIN synthea_raw.encounters e ON e.patient = p.id
WHERE p.deathdate IS NOT NULL 
  AND p.deathdate <> ''
  AND e.start::date > p.deathdate::date
  and e.description <> 'Death Certification'
ORDER BY (e.start::date - p.deathdate::date) desc

LIMIT 20;

-- Death age distribution

SELECT 
  EXTRACT(YEAR FROM AGE(deathdate::date, birthdate::date))::int AS age_at_death,
  COUNT(*) AS patients
FROM synthea_raw.patients
WHERE deathdate IS NOT NULL AND deathdate <> ''
GROUP BY 1
ORDER BY 1;



-- enounter table columns
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'synthea_raw' 
  AND table_name = 'encounters'
ORDER BY ordinal_position;

-- does any other table have "provider"
SELECT table_name, column_name 
FROM information_schema.columns
WHERE table_schema = 'synthea_raw' 
  AND column_name ILIKE '%provider%'
ORDER BY table_name, column_name;

-- provider distribution
SELECT 
  COUNT(DISTINCT provider)        AS providers_used,
  (SELECT COUNT(*) FROM synthea_raw.providers) AS providers_in_dim,
  COUNT(*)                        AS total_encounters,
  ROUND(COUNT(*)::numeric / NULLIF(COUNT(DISTINCT provider), 0), 0) AS avg_encounters_per_provider
FROM synthea_raw.encounters
WHERE provider <> '';


--procedures unique counts
SELECT 'conditions'    AS tbl, COUNT(DISTINCT code) AS distinct_codes, COUNT(*) AS total_rows FROM synthea_raw.conditions   WHERE code <> ''
UNION ALL
SELECT 'procedures',         COUNT(DISTINCT code),                   COUNT(*) FROM synthea_raw.procedures   WHERE code <> ''
UNION ALL
SELECT 'medications',        COUNT(DISTINCT code),                   COUNT(*) FROM synthea_raw.medications  WHERE code <> ''
UNION ALL
SELECT 'observations',       COUNT(DISTINCT code),                   COUNT(*) FROM synthea_raw.observations WHERE code <> ''
UNION ALL
SELECT 'immunizations',      COUNT(DISTINCT code),                   COUNT(*) FROM synthea_raw.immunizations WHERE code <> ''
UNION ALL
SELECT 'allergies',          COUNT(DISTINCT code),                   COUNT(*) FROM synthea_raw.allergies    WHERE code <> ''
UNION ALL
SELECT 'devices',            COUNT(DISTINCT code),                   COUNT(*) FROM synthea_raw.devices      WHERE code <> ''
ORDER BY distinct_codes DESC;


--
SELECT 'conditions'    AS tbl, "system" AS code_system, COUNT(*) AS rows, COUNT(DISTINCT code) AS distinct_codes
FROM synthea_raw.conditions    WHERE 'system' <> '' GROUP BY synthea_raw.conditions."system" 
UNION ALL
SELECT 'procedures',           "system", COUNT(*), COUNT(DISTINCT code) FROM synthea_raw.procedures   WHERE "system" <> '' GROUP BY synthea_raw.procedures."system" 
UNION ALL
SELECT 'medications',          "system", COUNT(*), COUNT(DISTINCT code) FROM synthea_raw.medications  WHERE "system" <> '' GROUP BY synthea_raw.medications."system" 
UNION ALL
SELECT 'observations',         "system", COUNT(*), COUNT(DISTINCT code) FROM synthea_raw.observations WHERE "system" <> '' GROUP BY synthea_raw.observations."system" 
UNION ALL
SELECT 'immunizations',        "system", COUNT(*), COUNT(DISTINCT code) FROM synthea_raw.immunizations WHERE "system" <> '' GROUP BY synthea_raw.immunizations."system" 
ORDER BY tbl, code_system;

select * from synthea_raw.conditions    WHERE 'system' <> '' GROUP BY 'system'
UNION all

SELECT column_name 
FROM information_schema.columns
WHERE table_schema = 'synthea_raw' AND table_name = 'immunizations'
ORDER BY ordinal_position;

 -- select * from synthea_raw."procedures" p 

SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'synthea_raw' AND table_name = 'claims_transactions'
ORDER BY ordinal_position;



SELECT 'conditions' AS tbl, "system" AS code_system, COUNT(*) AS rows, COUNT(DISTINCT code) AS distinct_codes
FROM synthea_raw.conditions WHERE "system" <> '' GROUP BY "system"
UNION ALL
SELECT 'procedures',  "system", COUNT(*), COUNT(DISTINCT code) FROM synthea_raw.procedures   WHERE "system" <> '' GROUP BY "system"
UNION ALL
SELECT 'medications', "system", COUNT(*), COUNT(DISTINCT code) FROM synthea_raw.medications  WHERE "system" <> '' GROUP BY "system"
UNION ALL
SELECT 'observations', "system", COUNT(*), COUNT(DISTINCT code) FROM synthea_raw.observations WHERE "system" <> '' GROUP BY "system"
UNION ALL
SELECT 'immunizations', "system", COUNT(*), COUNT(DISTINCT code) FROM synthea_raw.immunizations WHERE "system" <> '' GROUP BY "system"
ORDER BY tbl, code_system;



-- WHat costs exists in each table
--Schema Exploration
SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'synthea_raw' 
  AND table_name IN ('encounters', 'procedures', 'claims', 'claims_transactions', 'medications', 'immunizations')
  AND (column_name ILIKE '%cost%' 
    OR column_name ILIKE '%amount%' 
    OR column_name ILIKE '%payment%'
    OR column_name ILIKE '%coverage%'
    OR column_name ILIKE '%charge%')
ORDER BY table_name, column_name;


--Percentile distributions for null and 0 costs and averages and mean costs in the claims 
SELECT 
  COUNT(*) AS n_rows,
  COUNT(*) FILTER (WHERE amount IS NULL OR amount = '') AS n_null_or_empty,
  COUNT(*) FILTER (WHERE amount = '0' OR amount = '0.00') AS n_zero,
  ROUND(MIN(amount::numeric), 2) AS min_amt,
  ROUND(MAX(amount::numeric), 2) AS max_amt,
  ROUND(AVG(amount::numeric), 2) AS mean_amt,
  ROUND(PERCENTILE_CONT(0.05) WITHIN GROUP (ORDER BY amount::numeric)::numeric, 2) AS p05,
  ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY amount::numeric)::numeric, 2) AS median,
  ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY amount::numeric)::numeric, 2) AS p95,
  ROUND(PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY amount::numeric)::numeric, 2) AS p99
FROM synthea_raw.claims_transactions
WHERE amount IS NOT NULL AND amount <> '';


SELECT 
  encounterclass,
  COUNT(*) AS n,
  COUNT(*) FILTER (WHERE total_claim_cost IS NULL OR total_claim_cost = '') AS n_missing,
  ROUND(AVG(NULLIF(total_claim_cost, '')::numeric), 2) AS mean_total_cost,
  ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY NULLIF(total_claim_cost, '')::numeric)::numeric, 2) AS median_total_cost,
  ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY NULLIF(total_claim_cost, '')::numeric)::numeric, 2) AS p95_total_cost,
  ROUND(MAX(NULLIF(total_claim_cost, '')::numeric), 2) AS max_total_cost,
  ROUND(AVG(NULLIF(payer_coverage, '')::numeric), 2) AS mean_payer_coverage,
  ROUND(AVG(NULLIF(payer_coverage, '')::numeric / NULLIF(NULLIF(total_claim_cost, '')::numeric, 0)) * 100, 1) AS avg_pct_covered
FROM synthea_raw.encounters
GROUP BY encounterclass
ORDER BY mean_total_cost DESC;


-- Top 10 most expensive procedure codes by average cost
SELECT code, description, COUNT(*) AS n, ROUND(AVG(NULLIF(base_cost, '')::numeric), 2) AS avg_cost
FROM synthea_raw.procedures
WHERE base_cost IS NOT NULL AND base_cost <> ''
GROUP BY code, description
HAVING COUNT(*) > 100   -- exclude flukes
ORDER BY avg_cost DESC
LIMIT 10;


