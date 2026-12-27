# Power BI model

Import mode. Each file in `data/` is a table with the same name; `DataFolder` is a text parameter. `scripts/export_powerbi.py` writes the files from the dbt database.
The report is in [`report/`](report/), the checks are in [check_results.csv](check_results.csv), and [REPORT_NOTES.md](REPORT_NOTES.md) lists what was tested and what was not.

## Tables

| Table | One row per | Used for |
|---|---|---|
| Loan Months | lender, loan type and month end (28,893) | late money of the month, and what became of it one and three months later |
| Loan Type | loan type (8) | the types whose 30, 60 and 90 day steps can be followed; `Segment` is consumer or microcredit |
| Lender | lender (69), without names | `Pair` marks the seven lenders with enough payroll and car loans to compare |
| Month | month end, January 2015 to October 2026 | `Is Latest` and `Is Last Year` mark the months of the call list and of the rates |
| Pick | loan type | the choice on the first page; not related, so that the comparison charts keep all types |

## Relationships (one to many, single direction)

| One side | Many side |
|---|---|
| Month[Month End] | Loan Months[Month End] |
| Loan Type[Loan Type Key] | Loan Months[Loan Type Key] |
| Lender[Lender Key] | Loan Months[Lender Key] |

The columns `Followed ...` hold the money of the months that have a later report. A rate divides by them, so a lender that skips a report does not create a false recovery.

## Measures

| Measure | Meaning | DAX |
|---|---|---|
| Late Share | Money more than 30 days late as a share of the balance, last 12 months. | `CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Late] ), SUM ( 'Loan Months'[Balance] ) ), KEEPFILTERS ( 'Month'[Is Last Year] = TRUE () ) )` |
| Late Share 31-60 | Money 31-60 days late as a share of the balance, last 12 months. | `CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Late 31-60] ), SUM ( 'Loan Months'[Balance] ) ), KEEPFILTERS ( 'Month'[Is Last Year] = TRUE () ) )` |
| Late Share 61-90 | Money 61-90 days late as a share of the balance, last 12 months. | `CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Late 61-90] ), SUM ( 'Loan Months'[Balance] ) ), KEEPFILTERS ( 'Month'[Is Last Year] = TRUE () ) )` |
| Late Share Over 90 | Money more than 90 days late as a share of the balance, last 12 months. | `CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Late] ) - SUM ( 'Loan Months'[Late 31-60] ) - SUM ( 'Loan Months'[Late 61-90] ), SUM ( 'Loan Months'[Balance] ) ), KEEPFILTERS ( 'Month'[Is Last Year] = TRUE () ) )` |
| Roll 30 to 60 | Share of the 31-60 day money that is 61-90 days late a month later, last 12 months. | `CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Next 61-90] ), SUM ( 'Loan Months'[Followed 31-60] ) ), KEEPFILTERS ( 'Month'[Is Last Year] = TRUE () ) )` |
| Roll 60 to 90 | Share of the 61-90 day money that passes 90 days. Consumer loans: counted after three months; microcredit: after one. Blank when both are mixed. | `VAR Family = SELECTEDVALUE ( 'Loan Type'[Segment] ) VAR Consumer = CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Later 91-180] ), SUM ( 'Loan Months'[Followed 61-90 Three Months] ) ), KEEPFILTERS ( 'Month'[Is Last Year] = TRUE () ) ) VAR Micro = CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Next 91-120] ), SUM ( 'Loan Months'[Followed 61-90] ) ), KEEPFILTERS ( 'Month'[Is Last Year] = TRUE () ) ) RETURN SWITCH ( Family, "Consumer", Consumer, "Microcredit", Micro )` |
| Reaches 90 | Share of the 31-60 day money that is likely to pass 90 days: the two steps multiplied. | `[Roll 30 to 60] * [Roll 60 to 90]` |
| Late 31-60 Now | Money 31-60 days late in the latest month. | `CALCULATE ( SUM ( 'Loan Months'[Late 31-60] ), KEEPFILTERS ( 'Month'[Is Latest] = TRUE () ) )` |
| Late 61-90 Now | Money 61-90 days late in the latest month. | `CALCULATE ( SUM ( 'Loan Months'[Late 61-90] ), KEEPFILTERS ( 'Month'[Is Latest] = TRUE () ) )` |
| Late Over 90 Now | Money more than 90 days late in the latest month. | `CALCULATE ( SUM ( 'Loan Months'[Late] ) - SUM ( 'Loan Months'[Late 31-60] ) - SUM ( 'Loan Months'[Late 61-90] ), KEEPFILTERS ( 'Month'[Is Latest] = TRUE () ) )` |
| Balance Now | All money lent out in the latest month. | `CALCULATE ( SUM ( 'Loan Months'[Balance] ), KEEPFILTERS ( 'Month'[Is Latest] = TRUE () ) )` |
| Late Share Now | Late money as a share of the balance in the latest month. | `DIVIDE ( [Late 31-60 Now] + [Late 61-90 Now] + [Late Over 90 Now], [Balance Now] )` |
| Likely Past 90 | The 31-60 day money of the latest month times the share that usually passes 90 days, added up by loan type. | `SUMX ( VALUES ( 'Loan Type'[Loan Type] ), [Late 31-60 Now] * [Reaches 90] )` |
| Share of Likely | Part of all money likely to pass 90 days. | `DIVIDE ( [Likely Past 90], CALCULATE ( [Likely Past 90], REMOVEFILTERS ( 'Loan Type' ) ) )` |
| Payroll to Car | How many times as much payroll money as car money is likely to pass 90 days. | `DIVIDE ( CALCULATE ( [Likely Past 90], REMOVEFILTERS ( 'Loan Type' ), 'Loan Type'[Loan Type] = "Payroll loan" ), CALCULATE ( [Likely Past 90], REMOVEFILTERS ( 'Loan Type' ), 'Loan Type'[Loan Type] = "Car loan" ) )` |
| Consumer Late Share by Year | Late share of the six consumer loan types. | `CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Late] ), SUM ( 'Loan Months'[Balance] ) ), 'Loan Type'[Segment] = "Consumer" )` |
| Consumer Roll by Year | Slide from 30 to 60 days of the six consumer loan types. | `CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Next 61-90] ), SUM ( 'Loan Months'[Followed 31-60] ) ), 'Loan Type'[Segment] = "Consumer" )` |
| Consumer Roll Same Mix | The same slide if every loan type had kept its 2015 weight. | `VAR BaseYear = CALCULATE ( MIN ( 'Month'[Year] ), REMOVEFILTERS ( 'Month' ) ) VAR TypeList = CALCULATETABLE ( VALUES ( 'Loan Type'[Loan Type] ), 'Loan Type'[Segment] = "Consumer" ) VAR Mix = ADDCOLUMNS ( TypeList, "@w", CALCULATE ( SUM ( 'Loan Months'[Late 31-60] ), REMOVEFILTERS ( 'Month' ), 'Month'[Year] = BaseYear ), "@r", CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Next 61-90] ), SUM ( 'Loan Months'[Followed 31-60] ) ) ) ) RETURN IF ( NOT ISEMPTY ( 'Loan Months' ), DIVIDE ( SUMX ( Mix, [@w] * [@r] ), SUMX ( Mix, [@w] ) ) )` |
| Payroll Roll by Year | Slide from 30 to 60 days, payroll loans. | `CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Next 61-90] ), SUM ( 'Loan Months'[Followed 31-60] ) ), 'Loan Type'[Loan Type] = "Payroll loan" )` |
| Car Roll by Year | Slide from 30 to 60 days, car loans. | `CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Next 61-90] ), SUM ( 'Loan Months'[Followed 31-60] ) ), 'Loan Type'[Loan Type] = "Car loan" )` |
| Payroll Late Share by Year | Late share, payroll loans. | `CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Late] ), SUM ( 'Loan Months'[Balance] ) ), 'Loan Type'[Loan Type] = "Payroll loan" )` |
| Car Late Share by Year | Late share, car loans. | `CALCULATE ( DIVIDE ( SUM ( 'Loan Months'[Late] ), SUM ( 'Loan Months'[Balance] ) ), 'Loan Type'[Loan Type] = "Car loan" )` |
| Payroll Roll | Slide from 30 to 60 days, payroll loans, last 12 months. | `CALCULATE ( [Roll 30 to 60], 'Loan Type'[Loan Type] = "Payroll loan" )` |
| Car Roll | Slide from 30 to 60 days, car loans, last 12 months. | `CALCULATE ( [Roll 30 to 60], 'Loan Type'[Loan Type] = "Car loan" )` |

All measures sit in the table Key Measures. The folder Display holds texts and helpers for the charts.
