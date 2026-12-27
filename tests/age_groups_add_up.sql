-- The age groups must add up to the balance: at most 1 row in 1,000 may be off by more than 0.1%, and never the monthly total.
with rows_checked as (
    select b.month, b.balance, coalesce(sum(a.amount), 0) as by_age
    from {{ ref('stg_loan_book') }} as b
    left join {{ ref('fct_aging') }} as a using (month, lender_id, loan_type_id)
    where b.balance > 0
    group by b.month, b.lender_id, b.loan_type_id, b.balance
)
select 'rows' as problem from rows_checked having avg((abs(by_age / balance - 1) > 0.001)::int) > 0.001
union all
select 'month ' || month from rows_checked group by month having abs(sum(by_age) / sum(balance) - 1) > 0.001
