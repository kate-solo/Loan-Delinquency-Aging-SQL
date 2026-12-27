-- Can last year's roll rate predict next month's 61-90 day money, and is that better than assuming "same as this month"?
with monthly as (
    select month, loan_type, sum(d31_60) as d31_60, sum(d61_90) as d61_90, sum(d61_90_next_month) as actual,
        sum(d31_60) filter (where d61_90_next_month is not null) as base
    from {{ ref('fct_loan_month') }}
    join {{ ref('dim_loan_type') }} using (loan_type_id)
    where loan_type in (select loan_type from {{ ref('late_share_vs_roll_rate') }})
    group by all
),
guesses as (
    select *,
        -- only months that were already closed: the pair (month - 1, month) is the newest one known at the end of this month
        base * sum(actual) over before / sum(base) over before as by_roll_rate,
        d61_90 as same_as_now,
        count(*) over before as history
    from monthly
    window before as (partition by loan_type order by month rows between 12 preceding and 1 preceding)
)
select
    loan_type,
    count(*) as months,
    median(abs(by_roll_rate / actual - 1)) as error_roll_rate,
    median(abs(same_as_now / actual - 1)) as error_same_as_now,
    avg((abs(by_roll_rate - actual) < abs(same_as_now - actual))::int) as roll_rate_wins
from guesses
where history = 12 and actual > 0
group by loan_type
