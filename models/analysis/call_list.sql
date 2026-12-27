-- Which late money should be called first? The 31-60 day money of the latest month, times the share that usually passes 90 days.
select
    r.loan_type,
    sum(f.d31_60) as d31_60_now,
    r.reaches_90,
    sum(f.d31_60) * r.reaches_90 as expected_past_90,
    sum(f.d31_60) * r.reaches_90 / sum(sum(f.d31_60) * r.reaches_90) over () as share_of_expected
from {{ ref('fct_loan_month') }} as f
join {{ ref('dim_loan_type') }} as t using (loan_type_id)
join {{ ref('late_share_vs_roll_rate') }} as r using (loan_type)
where f.month = (select max(month) from {{ ref('fct_loan_month') }})
group by r.loan_type, r.reaches_90
