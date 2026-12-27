-- One row per lender, with its latest name. Group 22 holds state development funds, which the regulator leaves out of its headline ratios.
select lender_id, arg_max(lender_name, month) as lender_name, any_value(lender_group) <> 22 as is_credit_institution
from {{ ref('stg_loan_book') }}
group by lender_id
