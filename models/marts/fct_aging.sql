-- The ageing table in long form: one row per lender, loan type, month and age group. Loan types report different age groups.
with groups as (
    unpivot (select month, lender_id, loan_type_id, balance, not_late, d31_60, d61_90, d91_120, d91_180, over_120, over_180,
                    d31_90, d31_120, d121_180, d181_360, d361_540, over_360, over_540 from {{ ref('stg_loan_book') }})
    on not_late, d31_60, d61_90, d91_120, d91_180, over_120, over_180, d31_90, d31_120, d121_180, d181_360, d361_540, over_360, over_540
    into name age_group value amount
)
select month, lender_id, loan_type_id, age_group, amount
from groups
where amount <> 0
