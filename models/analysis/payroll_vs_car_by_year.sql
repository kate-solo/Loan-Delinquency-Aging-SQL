-- Is it luck that payroll loans recover worse than car loans, or does it hold in every year?
select
    year(month) as year,
    sum(late) filter (where loan_type = 'Payroll loan') / sum(balance) filter (where loan_type = 'Payroll loan') as payroll_late_share,
    sum(late) filter (where loan_type = 'Car loan') / sum(balance) filter (where loan_type = 'Car loan') as car_late_share,
    sum(d61_90_next_month) filter (where loan_type = 'Payroll loan')
        / sum(d31_60) filter (where loan_type = 'Payroll loan' and d61_90_next_month is not null) as payroll_roll,
    sum(d61_90_next_month) filter (where loan_type = 'Car loan')
        / sum(d31_60) filter (where loan_type = 'Car loan' and d61_90_next_month is not null) as car_roll
from {{ ref('fct_loan_month') }}
join {{ ref('dim_loan_type') }} using (loan_type_id)
group by year
