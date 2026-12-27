<!-- Generated from README.template.md by scripts/report.py; every number comes from results/summary.json. -->
# Loan delinquency ageing in SQL: 30, 60, 90 days late

**Business question:** when a loan is 30 days late, will the money come back, and which late loans should the bank call first?

## Answer: {{pay_roll}} against {{car_roll}}

**A month after going 30 days late, {{pay_roll}} of late payroll-loan money had become 60 days late. For car loans it was {{car_roll}}.** The usual report shows the
opposite picture: car loans look like the problem ({{car_late}} of the balance is late) and payroll loans look safe ({{pay_late}}).

![Late share and roll rate by loan type](results/late_share_vs_roll_rate.png)

## What I would recommend

1. **Call by roll rate, not by the size of the late pile.** In {{last_month}} both piles in the 31-60 day group were about equal ({{pay_now}} and {{car_now}} billion
   pesos), but about {{pay_past}} billion of the payroll money is likely to pass 90 days, against {{car_past}} billion for cars: {{times}} times as much.
2. **Treat a late payroll loan as urgent from day 31.** The instalment is taken from the salary, so a missed one may mean the salary has stopped. That
   explanation is my reading; the data does not show the reason.
3. **Put roll rates next to the late share in the monthly report.** Consumer loans are about as often late as in {{year_first}} ({{late_first}} then, {{late_last}} now),
   but the share that slides from 30 to 60 days rose from {{roll_first}} to {{roll_last}}. The late share alone hides this.

## Power BI report

[![Pages of the Power BI report: payroll loans are rarely late, but 72% of their late money slides from 30 to 60 days within a month, against 42% for car loans](docs/powerbi-demo.gif)](docs/powerbi-1.png)

Open `powerbi/report/LoanAging.pbix` in Power BI Desktop: the data is inside. To use the project version, open `powerbi/report/LoanAging.pbip`, set the `DataFolder` parameter to your local `powerbi/data/` folder and refresh.

More pages: [call list](docs/powerbi-2.png), [since 2015](docs/powerbi-3.png). Model, measures and checks: [`powerbi/`](powerbi/MODEL.md), [notes](powerbi/REPORT_NOTES.md).

## The call list, {{last_month}}

| Loan type | Late share | 30 → 60 days | 60 → 90+ days | 31-60 days late now | Likely to pass 90 days |
|---|---|---|---|---|---|
{{aging_table}}

Money in billion Colombian pesos; rates from the last 12 months. Small microcredit is weak on both counts: often late and hard to bring back.

## Data model

```mermaid
erDiagram
    dim_lender ||--o{ fct_loan_month : lender_id
    dim_loan_type ||--o{ fct_loan_month : loan_type_id
    dim_lender ||--o{ fct_aging : lender_id
    dim_loan_type ||--o{ fct_aging : loan_type_id
    fct_loan_month { date month
                     double balance
                     double d31_60
                     double d61_90_next_month }
    fct_aging { date month
                varchar age_group
                double amount }
```

`staging` translates and cleans, `marts` holds the star schema, `analysis` answers the questions. DuckDB + dbt; Python only draws the chart.

## Queries worth reading

**[fct_loan_month.sql](models/marts/fct_loan_month.sql)** puts next month's 61-90 day money beside this month's 31-60 day money, and only if the next report exists:

```sql
case when lead(month) over by_book = last_day(month + 1)
     then lead(d61_90) over by_book end as d61_90_next_month
```

**[roll_rate_by_year.sql](models/analysis/roll_rate_by_year.sql)** asks whether late money got harder to bring back or whether banks just lend differently now: with the
{{year_first}} mix of loan types the result is {{roll_same_mix}}, so the mix is not the reason. **[forecast_check.sql](models/analysis/forecast_check.sql)** tests the roll rate as a forecast.

## How it was checked

- **Against the regulator:** {{published}} figures it reported between 2023 and 2025, as quoted in the press, match within {{published_gap}} (percentage points or trillion pesos).
- **Is it luck?** Payroll loans recover worse than car loans in {{years_true}} of {{years}} years. The gap grew from {{gap_first}} to {{gap_last}} points.
- **Is it the mix of banks?** The same holds inside {{pairs_true}} of the {{pairs}} lenders with enough of both loan types.
- **Does it predict?** Last year's roll rate forecasts next month's 61-90 day money with a typical error of {{err_min}} to {{err_max}}; assuming "same as this month" gives
  {{naive_min}} to {{naive_max}}. It is better for {{better}} of {{types}} loan types, but for car loans it wins only {{car_wins}} of the months.
- **Broken on purpose:** `scripts/negative_control.sh` counts subtotals twice, swaps two labels and drops a lender. A test fails each time, as it should.

## Limits

- These are totals per lender, not single loans. A roll rate here is a **net flow**: loans that slide, minus what is paid, written off or sold. A bank should
  repeat this with its own account data.
- "Late" starts at 31 days, because the source counts loans up to 30 days late as current.
- Beyond 90 days the source has one group of three months for consumer loans, but one month for microcredit. Compare the 60 → 90+ column only within each family.
- Housing and business loans are in the ageing table but not in the roll rates: the source does not split their 30, 60 and 90 day steps.
- One country, in pesos that are not adjusted for inflation. Other markets may rank differently.

## Run it

```bash
pip install -r requirements.txt && uv tool install dbt-oss==2.0.15
bash scripts/download.sh                       # about 37 MB, stored as 8 MB
dbt build --profiles-dir . && python scripts/report.py
```

## Data and licence

- [Distribución de cartera por producto](https://www.datos.gov.co/d/rvii-eis8), Superintendencia Financiera de Colombia, CC BY-SA 4.0: {{months}} months ({{first_month}} to
  {{last_month}}), {{lenders}} lenders. Changes: names translated, subtotal lines removed. The small extract in `data/sample` and the tables in `powerbi/data` keep the same licence.
- Code: MIT.

Independent portfolio project by Kateryna Ipek. It is not affiliated with the regulator or any lender and uses no employer's data or systems.
