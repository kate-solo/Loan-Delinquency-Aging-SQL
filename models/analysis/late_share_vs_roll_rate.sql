-- Do the loan types that are late most often also lose the most once they are late? Last 12 months, all lenders.
select
    t.loan_type,
    t.segment,
    sum(late) / sum(balance) as late_share,
    {{ roll_30_to_60() }} as roll_30_to_60,
    {{ roll_60_to_90() }} as roll_60_to_90,
    roll_30_to_60 * roll_60_to_90 as reaches_90,
    sum(d31_60) / count(distinct month) as avg_d31_60,
    rank() over (order by late_share desc) as rank_by_late_share,
    rank() over (order by roll_30_to_60 desc) as rank_by_roll
from {{ ref('fct_loan_month') }}
join {{ ref('dim_loan_type') }} as t using (loan_type_id)
where t.has_monthly_steps and {{ last_twelve_months() }}
group by all
having avg_d31_60 > 50e9  -- leaves out two very small books: staff loans and small-amount loans
