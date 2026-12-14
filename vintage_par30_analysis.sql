WITH cohort_base AS (
    -- Step 1: Lock in true cohort size and disbursed principal per origination month
    SELECT
        date_trunc('month', l.disbursement_date)::date AS cohort_month,
        COUNT(l.loan_id) AS total_loans_disbursed,
        SUM(l.principal_amount) AS total_principal_disbursed
    FROM credit.loans l
    WHERE l.disbursement_date >= '2025-11-01'::date - INTERVAL '6 months'--that is, "starts from May 1 2025 
      AND l.disbursement_date < '2025-10-30'::date -- "maxes at 29 October 2025"
    GROUP BY 1
    
),
monthly_snapshots AS (
    -- Step 2: Deduplicate daily snapshots to keep ONLY the latest observation_date per loan per month
    SELECT DISTINCT ON (dh.loan_id, date_trunc('month', dh.observation_date))
    
        dh.loan_id,
        dh.observation_date,
        date_trunc('month', dh.observation_date)::date AS obs_month,
        dh.dpd,
        dh.outstanding_principal
        FROM credit.dpd_history dh
    ORDER BY dh.loan_id, date_trunc('month', dh.observation_date), dh.observation_date DESC
),
cohort_delinquency AS (
    -- Step 3: Calculate Months on Book (MOB) and PAR 30+ at each month-end snapshot
    SELECT
        date_trunc('month', l.disbursement_date)::date AS cohort_month,
        ms.observation_date AS snapshot_date,
        
       (EXTRACT(YEAR FROM ms.observation_date) - EXTRACT(YEAR FROM l.disbursement_date)) * 12 +
        (EXTRACT(MONTH FROM ms.observation_date) - EXTRACT(MONTH FROM l.disbursement_date)) AS mob, 
        
        COUNT(DISTINCT CASE WHEN ms.dpd >
        30 THEN l.loan_id END) AS par30_loans,
        SUM(CASE WHEN ms.dpd > 30 THEN ms.outstanding_principal ELSE 0 END) AS par30_principal
        
    FROM credit.loans l
    JOIN monthly_snapshots ms
      ON l.loan_id = ms.loan_id
    WHERE l.disbursement_date >= '2025-11-01'::date - INTERVAL '6 months'
    AND l.disbursement_date < '2025-10-30'::date
      AND ms.obs_month >= date_trunc('month', l.disbursement_date)::date
    GROUP BY 1, 2, 3
)
-- Step 4: Final Vintage Cohort Table
SELECT
    cb.cohort_month,
    cb.total_loans_disbursed,
    cb.total_principal_disbursed,
    cd.snapshot_date,
    cd.mob,
    cd.par30_loans,
    cd.par30_principal,
    ROUND((cd.par30_principal * 100.0) / NULLIF(cb.total_principal_disbursed, 0), 2) AS vintage_par30_pct
FROM cohort_base cb
JOIN cohort_delinquency cd
  ON cb.cohort_month = cd.cohort_month
ORDER BY cb.cohort_month ASC, cd.mob ASC;
