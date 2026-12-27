-- A lender, loan type and month may appear only once. Subtotal lines would break this.
select month, lender_id, loan_type_id from {{ ref('stg_loan_book') }} group by all having count(*) > 1
