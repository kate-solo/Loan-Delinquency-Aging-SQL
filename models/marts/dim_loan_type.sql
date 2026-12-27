-- One row per loan type, and whether its 30/60/90-day steps can be followed month by month (only consumer and microcredit report them).
select loan_type_id, loan_type, segment, segment in ('Consumer', 'Microcredit') as has_monthly_steps
from {{ ref('loan_types') }}
