-- The source splits the same balance a second way, by risk rating A to E. Both splits must agree: at most 1 row in 1,000 may differ by over 1%.
-- Some lenders leave the rating columns at zero; those rows cannot be compared.
select 'too many rows disagree' as problem
from {{ ref('stg_loan_book') }}
where balance_by_rating > 0 and balance > 0
having avg((abs(balance_by_rating / balance - 1) > 0.01)::int) > 0.001
