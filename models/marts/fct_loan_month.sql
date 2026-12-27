-- One row per lender, loan type and month, with the late money of this month and what became of it later.
-- A later month is only used if it really is the next month: a lender that skipped a report must not create a false recovery.
select
    b.month,
    b.lender_id,
    b.loan_type_id,
    b.balance,
    b.balance - b.not_late as late,
    b.not_late,
    b.d31_60,
    b.d61_90,
    b.late_customers,
    case when lead(b.month) over by_book = last_day(b.month + 1) then lead(b.d61_90) over by_book end as d61_90_next_month,
    case when lead(b.month) over by_book = last_day(b.month + 1) then lead(b.d31_60) over by_book end as d31_60_next_month,
    -- the 91-180 group three months from now holds whatever is left of the 61-90 groups of this month and the two after it
    case when lead(b.month, 3) over by_book = last_day(b.month + interval 3 month)
        then b.d61_90 + lead(b.d61_90) over by_book + lead(b.d61_90, 2) over by_book end as d61_90_three_months,
    case when lead(b.month, 3) over by_book = last_day(b.month + interval 3 month) then lead(b.d91_180, 3) over by_book end as d91_180_in_three_months,
    case when lead(b.month) over by_book = last_day(b.month + 1) then lead(b.d91_120) over by_book end as d91_120_next_month
from {{ ref('stg_loan_book') }} as b
window by_book as (partition by b.lender_id, b.loan_type_id order by b.month)
