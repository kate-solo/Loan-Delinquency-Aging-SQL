# Report notes

**Checks**
- 206 of 206 comparisons with `expected.json` match, run as real DAX queries: 8 loan types, 12 years, 7 lenders and the total. Details: `check_results.csv`.
- `expected.json` comes from the dbt results, not from the exported tables. The dbt SQL was run again on the full download first: 228 of 228 numbers in `results/summary.json` came out the same, and no row failed the five tests in `tests/`.
- Negative control: with the relationship from Loan Type to Loan Months switched off 204 of 206 comparisons fail; with a plus instead of a times sign in Reaches 90, 26 fail. Both undone, 0 fail.

**Good to know**
- The headline on each page is fixed. The figures and the red bar on the first page follow the choice of the loan type.
- "Past 90 days" means up to 180 days for consumer loans and up to 120 days for microcredit, because the source groups them differently. Compare within a family. Without a choice of one family the rate from 60 to 90 days stays empty on purpose.
- Rates are net flows per lender, not single loans: money that slides on, minus what is paid, written off or sold.
- Two very small books are left out, as in the call list: staff loans and small-amount loans.
- Lenders are shown without names. Money is in Colombian pesos, not adjusted for inflation; 2026 covers January to October.

**Open it**
- `LoanAging.pbix` holds the data. `LoanAging.pbip` is the project: set `DataFolder` to your own `powerbi/data/` path (with a final backslash) and refresh.

**Not tested**
- Filters were tested by presetting choices and reloading, not by mouse clicks. Screen reader, Power BI Service, mobile layout and other Desktop versions were not tested.
