-- Or is it a different mix of lenders? Compare the two loan types inside the same lender (at least 1 billion pesos in the 31-60 group of each).
with by_lender as (
    select lender_id, loan_type, sum(d31_60) / count(distinct month) as avg_d31_60, {{ roll_30_to_60() }} as roll
    from {{ ref('fct_loan_month') }}
    join {{ ref('dim_loan_type') }} using (loan_type_id)
    where loan_type in ('Payroll loan', 'Car loan') and {{ last_twelve_months() }}
    group by all
    having avg_d31_60 > 1e9
)
select row_number() over (order by p.roll - c.roll desc) as pair_no, p.roll as payroll_roll, c.roll as car_roll
from by_lender as p
join by_lender as c using (lender_id)
where p.loan_type = 'Payroll loan' and c.loan_type = 'Car loan'
