# Credit Risk Cohort Vintage Analysis (PostgreSQL)

## 📌 Overview
A PostgreSQL cohort vintage analysis tracking **Portfolio at Risk 30+ (PAR 30+)** across **Months on Book (MOB)** for monthly loan cohorts (May – October 2025). Built to isolate true credit deterioration from overall portfolio growth.

## 🛠️ How the SQL Pipeline Works (`vintage_par30_analysis.sql`)

- **1. `cohort_base`:** Locks original disbursed loan counts and principal per cohort so early payoffs don't distort later MOB denominators.
- **2. `monthly_snapshots`:** Deduplicates **87M+ daily DPD logs** down to one month-end snapshot per loan using `DISTINCT ON` + `ORDER BY ... DESC` and partition date pruning.
- **3. `cohort_delinquency`:** Calculates calendar `MOB` across year boundaries and aggregates `PAR 30+` loan counts and exposed principal via conditional `CASE WHEN`.
- **4. Final Output:** Computes `vintage_par30_pct` using decimal-safe division and `NULLIF` zero-division protection.

## 📊 Key Insights & Next Steps

- **Peak Deterioration:** The **September 2025** cohort recorded the highest PAR 30+ rate, peaking at **3.86%** (`₦34.41M` exposed principal across 64 loans) at **MOB 10** (`2026-07-31`), compared to **2.54%** for the **July 2025** cohort at MOB 12.
- **Data Caveat:** The `2026-08-13` snapshot reflects a partial mid-month cutoff rather than a full month-end close.
- **Action:** Segment the September 2025 cohort by credit tier and loan size to tighten underwriting cut-offs, and trigger early collections outreach at `1–7 DPD`.
- **Next:** Add risk-tier segmentation and month-over-month **Roll Rate / Cure Rate** tracking.
