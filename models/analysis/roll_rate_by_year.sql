-- Is late consumer money harder to bring back than it used to be, and is that only because banks now lend differently?
-- "same_mix" keeps every loan type at its 2015 weight, so only the behaviour inside each type can move it.
with by_type as (
    select year(month) as year, loan_type, {{ roll_30_to_60() }} as roll, sum(d31_60) as weight
    from {{ ref('fct_loan_month') }}
    join {{ ref('dim_loan_type') }} using (loan_type_id)
    where segment = 'Consumer' and loan_type not in ('Staff loan, consumer', 'Small-amount loan')
    group by all
),
base as (select loan_type, weight / sum(weight) over () as weight_first_year from by_type where year = (select min(year) from by_type)),
actual as (
    select year(month) as year, sum(late) / sum(balance) as late_share, {{ roll_30_to_60() }} as roll
    from {{ ref('fct_loan_month') }}
    join {{ ref('dim_loan_type') }} using (loan_type_id)
    where segment = 'Consumer' and loan_type not in ('Staff loan, consumer', 'Small-amount loan')
    group by all
)
select a.year, a.late_share, a.roll, sum(t.roll * b.weight_first_year) as roll_same_mix
from actual as a
join by_type as t using (year)
join base as b using (loan_type)
group by all
