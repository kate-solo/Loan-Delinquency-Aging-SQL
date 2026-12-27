-- Do our totals match what the regulator reported at the time? Housing counts as late only after four months in the official ratio.
with ours as (
    select
        b.month,
        100 * sum(case when t.segment = 'Housing' then d121_180 + d181_360 + d361_540 + over_540 else balance - not_late end) / sum(balance) as late_share,
        sum(balance - not_late) filter (where t.segment = 'Consumer') / 1e12 as late_consumer
    from {{ ref('stg_loan_book') }} as b
    join {{ ref('dim_lender') }} as l using (lender_id)
    join {{ ref('dim_loan_type') }} as t using (loan_type_id)
    where l.is_credit_institution
    group by b.month
)
select p.month, p.measure, p.published, case when p.measure like 'late share%' then o.late_share else o.late_consumer end as ours, p.source
from {{ ref('published_figures') }} as p
join ours as o using (month)
