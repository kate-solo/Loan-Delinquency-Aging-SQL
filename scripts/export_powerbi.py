"""Writes the tables of the Power BI model and the expected numbers from the dbt database. Lenders get neutral keys, no names."""
import json
import os
import pathlib

import duckdb

con = duckdb.connect(os.environ.get("AGING_DB", "aging.duckdb"), read_only=True)
out = pathlib.Path("powerbi/data")
out.mkdir(parents=True, exist_ok=True)

con.execute("create temp table lender as select lender_id, row_number() over (order by md5(lender_id)) as k from dim_lender")
con.execute("create temp table loan_type as select loan_type_id, loan_type, segment from dim_loan_type where loan_type in (select loan_type from late_share_vs_roll_rate)")
con.execute("create temp table latest as select max(month) as m from fct_loan_month")
# The same pairs as payroll_vs_car_same_lender.sql, with the key of the lender beside the number of the pair
con.execute("""create temp table pair as
    with r as (select lender_id, loan_type, sum(d31_60) / count(distinct month) as size,
                      sum(d61_90_next_month) / sum(d31_60) filter (where d61_90_next_month is not null) as roll
               from fct_loan_month join dim_loan_type using (loan_type_id), latest
               where loan_type in ('Payroll loan', 'Car loan') and month >= last_day(m - interval 12 month) group by all having size > 1e9)
    select lender_id, row_number() over (order by p.roll - c.roll desc) as pair_no
    from r as p join r as c using (lender_id) where p.loan_type = 'Payroll loan' and c.loan_type = 'Car loan'""")

tables = {
    "Loan Months": """select month as "Month End", k::int as "Lender Key", loan_type_id::int as "Loan Type Key", balance as "Balance", late as "Late",
            coalesce(d31_60, 0) as "Late 31-60", coalesce(d61_90, 0) as "Late 61-90", d61_90_next_month as "Next 61-90",
            case when d61_90_next_month is not null then d31_60 end as "Followed 31-60",
            d91_180_in_three_months as "Later 91-180", d61_90_three_months as "Followed 61-90 Three Months",
            d91_120_next_month as "Next 91-120", case when d91_120_next_month is not null then d61_90 end as "Followed 61-90"
        from fct_loan_month join loan_type using (loan_type_id) join lender using (lender_id) order by all""",
    "Loan Type": """select loan_type_id::int as "Loan Type Key", loan_type as "Loan Type", segment as "Segment" from loan_type order by 1""",
    "Pick": """select loan_type_id::int as "Sort", loan_type as "Pick" from loan_type order by 1""",
    "Lender": """select k::int as "Lender Key", case when pair_no is not null then 'Lender ' || pair_no end as "Pair", pair_no::int as "Pair Sort"
        from lender left join pair using (lender_id) order by 1""",
    "Month": """select distinct month as "Month End", year(month)::int as "Year", strftime(month, '%b %Y') as "Month", month = m as "Is Latest",
            month >= last_day(m - interval 12 month) as "Is Last Year" from fct_loan_month, latest order by 1""",
}
for name, sql in tables.items():
    con.execute(f"copy ({sql}) to '{out.as_posix()}/{name}.parquet' (format parquet, compression zstd)")
    print(name, con.execute(f"select count(*) from '{out.as_posix()}/{name}.parquet'").fetchone()[0])


def rows(sql):
    cur = con.execute(sql)
    return [dict(zip([c[0] for c in cur.description], r)) for r in cur.fetchall()]


# Expected numbers come from the published dbt results, not from the exported tables
expected = {"By loan type": {}, "By year": {}, "By lender": {}, "By month": {}}
for r in rows("""select r.*, s.share_30, s.share_60, s.share_90, c.d31_60_now, c.expected_past_90, c.share_of_expected, n.d61_90 as d61_90_now, n.late - n.d31_60 - n.d61_90 as over_90_now, n.late / n.balance as late_share_now
        from late_share_vs_roll_rate as r join call_list as c using (loan_type)
        join (select loan_type, sum(balance) as balance, sum(late) as late, sum(d31_60) as d31_60, sum(d61_90) as d61_90
              from fct_loan_month join dim_loan_type using (loan_type_id), latest where month = m group by 1) as n using (loan_type)
        join (select loan_type, sum(d31_60) / sum(balance) as share_30, sum(d61_90) / sum(balance) as share_60, sum(late - d31_60 - d61_90) / sum(balance) as share_90
              from fct_loan_month join dim_loan_type using (loan_type_id), latest where month >= last_day(m - interval 12 month) group by 1) as s using (loan_type) order by 1"""):
    expected["By loan type"][f"Loan Type = {r['loan_type']}"] = {
        "Late Share": r["late_share"], "Roll 30 to 60": r["roll_30_to_60"], "Roll 60 to 90": r["roll_60_to_90"], "Reaches 90": r["reaches_90"],
        "Late 31-60 Now": r["d31_60_now"], "Late 61-90 Now": r["d61_90_now"], "Late Over 90 Now": r["over_90_now"], "Late Share Now": r["late_share_now"],
        "Late Share 31-60": r["share_30"], "Late Share 61-90": r["share_60"], "Late Share Over 90": r["share_90"],
        "Likely Past 90": r["expected_past_90"], "Share of Likely": r["share_of_expected"]}
for r in rows("select t.*, p.* exclude (year) from roll_rate_by_year as t join payroll_vs_car_by_year as p using (year) order by year"):
    expected["By year"][f"Year = {r['year']}"] = {
        "Consumer Late Share by Year": r["late_share"], "Consumer Roll by Year": r["roll"], "Consumer Roll Same Mix": r["roll_same_mix"],
        "Payroll Roll by Year": r["payroll_roll"], "Car Roll by Year": r["car_roll"], "Payroll Late Share by Year": r["payroll_late_share"], "Car Late Share by Year": r["car_late_share"]}
for r in rows("from payroll_vs_car_same_lender order by pair_no"):
    expected["By lender"][f"Pair = Lender {r['pair_no']}"] = {"Payroll Roll": r["payroll_roll"], "Car Roll": r["car_roll"]}
t = rows("select sum(d31_60_now) as a, sum(expected_past_90) as b, max(expected_past_90) filter (where loan_type = 'Payroll loan') / max(expected_past_90) filter (where loan_type = 'Car loan') as c from call_list")[0]
expected["By month"]["total"] = {"Late 31-60 Now": t["a"], "Likely Past 90": t["b"], "Payroll to Car": t["c"], "Share of Likely": 1.0}
expected["Allowed gap"] = "rates 0.000001, money 1 peso"
pathlib.Path("powerbi/expected.json").write_text(json.dumps(expected, indent=1) + "\n", encoding="utf-8", newline="\n")
print(sum(len(v) for k in ("By loan type", "By year", "By lender", "By month") for v in expected[k].values()), "expected numbers")
