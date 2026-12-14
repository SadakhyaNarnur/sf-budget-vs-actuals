# SF Budget vs. Actuals

dbt + Snowflake project comparing SF's adopted budget to actual spending/revenue, using two public DataSF datasets. Built for the Controller's Office take-home exercise.

## Data Collection

Both datasets come from [DataSF](https://data.sfgov.org), which runs on the Socrata platform. I pulled them using the SODA API (Socrata Open Data API) with a `$where` filter for fiscal year >= 2022 and a `$limit` high enough to get all rows, then exported as CSV:

- **Budget** (dataset ID `xdgd-c79v`): ~175K rows
- **Spending & Revenue** (dataset ID `bpnb-jwfb`): ~154K rows

I loaded the CSVs into Snowflake manually using `PUT` and `COPY INTO` against a `RAW_FINANCIAL` schema. In production, a scheduled script would make the same API calls and load automatically.

I filtered to FY2022+ because the City changed its code format around FY2018. From 2022 on, department/account/fund codes are consistent across both files, which I verified by running full outer joins on the codes between the two staging views.

## Approach

I used dbt's four-layer pattern (raw > staging > intermediate > marts) with a star schema.

Both datasets share three hierarchies - organization, account, and fund - so I built one dimension per hierarchy keyed on codes (not names, since names change across years). Each dimension unions both sources and keeps the latest name per code. The fact tables hash the same codes from staging to get matching surrogate keys.

The main output is `fct_budget_vs_actuals`, a full outer join of budget and actuals aggregated to their shared grain. Full outer join because I didn't want to silently lose unbudgeted spending or unfunded budget lines. I aggregate each side in a CTE first to avoid fan-out.

Variance = budget - actuals, so positive means under budget.

A few other decisions:
- `revenue_or_spending` stays on fact rows, not in the account dimension - same account code can be both
- Intermediate models are views - zero storage cost but I can query them when debugging
- Fiscal year range (FY2022–2027) is set via dbt vars so it's easy to change

## FY2026 Spending Rankings

**All funds:** Retirement System, Health Service System, Airport Commission, PUC, Public Works are most over budget.

**Operating only:** Public Health, MTA, Public Works, Superior Court.

The all-funds ranking is misleading - Retirement System tops it because of pension payouts, which are fiduciary funds the City passes through, not discretionary spending. The operating-only ranking filters to `fund_category_code = '1'` and drops fiduciary fund types (pension, agency, trust), which is a fairer comparison.

## Testing

67 tests total. The important ones:

- Every surrogate key is unique and not null (catches dimension duplicates)
- Every fact foreign key exists in its dimension (catches orphaned rows)
- `fct_budget_vs_actuals` has one row per grain (catches join fan-out)
- Three tie-back tests sum budget and actuals by year and department spending against the raw tables - any difference > $0.01 fails

All pass on `dbt build`.

## For a Finance Manager

This pipeline takes two datasets the City publishes - the adopted budget and actual spending/revenue - and turns them into tables where you can compare what was planned vs. what was spent, at any level of detail.

It cleans the raw data, builds lookup tables for departments, accounts, and funds (handling renamed departments so they don't show up twice), then joins budget to actuals. The result shows budget, actual, the dollar gap, and percent used for every combination of department, account, fund, and year.

Two reports rank which departments went most over or under budget last year - one with all funds, one with just operating funds for a cleaner comparison.

All final numbers are tested against the raw data to confirm nothing was lost or doubled.

## Assumptions

- FY2022+ only - the City changed code formats around FY2018, codes are consistent from 2022 on
- FY2027 flagged as partial (ends June 30, 2027) so rankings use FY2026
- "Budget" means adopted budget, not mid-year revisions
- Raw data loaded manually via CSV; in production this would be a SODA API extract
- SCD Type 1 - renamed departments keep the latest name only

## How to Run

Needs Python 3.12+, Snowflake with source tables in `RAW_FINANCIAL`, and `~/.dbt/profiles.yml` set up.

```
source dbt-env/bin/activate
dbt deps
dbt build
```

`dbt build` runs everything in order and stops downstream if a test fails.