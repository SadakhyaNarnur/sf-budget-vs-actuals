# SF Budget vs. Actuals

dbt + Snowflake project comparing SF's adopted budget to actual spending/revenue, using two public DataSF datasets. Built for the Controller's Office take-home exercise.

## Data Collection

Both datasets come from [DataSF](https://data.sfgov.org), which runs on the Socrata platform. I pulled them using the SODA API (Socrata Open Data API) with a `$where` filter for fiscal year >= 2022 and a `$limit` high enough to get all rows, then exported as CSV:

- **Budget** (dataset ID `xdgd-c79v`): ~175K rows
- **Spending & Revenue** (dataset ID `bpnb-jwfb`): ~154K rows

I loaded the CSVs into Snowflake database `RAW` with a schema called `SF_FINANCIAL`. In production, a scheduled script would make the same API calls and load automatically.

I filtered to FY2022+ because the City changed its code format around FY2018. From 2022 on, department/account/fund codes are consistent across both files, which I verified by running full outer joins on the codes between the two staging views.

## Approach

I used four-layer pipeline (raw > staging > intermediate > marts) with a star schema.

Both datasets share three hierarchies - organization, account, and fund - so I built one dimension per hierarchy keyed on codes (not names, since names change across years). Each dimension unions both sources and keeps the latest name per code. The fact tables hash the same codes from staging to get matching surrogate keys.

The main output is `fct_budget_vs_actuals`, a full outer join of budget and actuals aggregated to their shared grain. Full outer join because I didn't want to silently lose unbudgeted spending or unfunded budget lines. I aggregate each side in a CTE first to avoid fan-out.

Variance = budget - actuals, so positive means under budget.

A few other decisions:
- Intermediate models are views - zero storage cost but I can query them when debugging
- Fiscal year range (FY2022 - 2027) is set via dbt vars so it's easy to change

## FY2026 Spending Rankings

**All funds:** Retirement System, Health Service System, Airport Commission, PUC, Public Works are most over budget.

**Operating only:** Public Health, MTA, Public Works, Superior Court.

The all-funds ranking is misleading - Retirement System tops it because of pension payouts, which are fiduciary funds the City passes through, not discretionary spending. The operating-only ranking filters to `fund_category_code = '1'` and drops fiduciary fund types (pension, agency, trust), which is a fairer comparison.

## Testing

49 tests total. The important ones:

- Every surrogate key is unique and not null (catches dimension duplicates)
- Every fact foreign key exists in its dimension (catches orphaned rows)
- `fct_budget_vs_actuals` has one row per grain (catches join fan-out)
- Three tie-back tests compare budget totals, actuals totals and department spending against the raw tables. Any difference > $0.01 fails

All pass on `dbt build`.

## Summary for a Finance Manager

This data pipeline combines San Francisco's published budget with its recorded spending and revenue, producing the data needed to compare budgets with actuals. Spending and revenue stay separate, and for each the data provides the budgeted amount, actual amount, dollar difference, and percentage of budget used. Figures can be totaled by department or broken down by program, account, or fund to see where differences come from.

For each fiscal year, the pipeline checks budget and actual totals against the City's published data, separately for spending and revenue. It also checks each department's spending total by year.

## Assumptions

- FY2022+ only - the City changed code formats around FY2018, codes are consistent from 2022 on
- FY2027 flagged as partial (ends June 30, 2027) so rankings use FY2026
- "Budget" means adopted budget, not mid-year revisions
- Raw data loaded manually via CSV; in production this would be a SODA API extract
- SCD Type 1 - renamed departments keep the latest name only

## How to Run

Needs Python 3.12, Snowflake with source tables in `RAW_FINANCIAL`, and `~/.dbt/profiles.yml` set up.

```
source .venv/bin/activate
dbt deps
dbt build
```

`dbt build` runs everything in order and stops downstream if a test fails.
