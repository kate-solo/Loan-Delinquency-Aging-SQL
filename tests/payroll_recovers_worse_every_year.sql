-- The main finding must hold in each year, not only on average.
select year from {{ ref('payroll_vs_car_by_year') }} where payroll_roll <= car_roll or payroll_late_share >= car_late_share
