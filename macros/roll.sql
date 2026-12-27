{# Share of the 31-60 day money that is 61-90 days late one month later. #}
{% macro roll_30_to_60() %}
    sum(d61_90_next_month) / sum(d31_60) filter (where d61_90_next_month is not null)
{% endmacro %}

{# Share of the 61-90 day money that is still unpaid beyond 90 days (up to 180 for consumer loans, up to 120 for microcredit). #}
{% macro roll_60_to_90() %}
    case when sum(d91_180_in_three_months) > 0 then sum(d91_180_in_three_months) / sum(d61_90_three_months)
         else sum(d91_120_next_month) / sum(d61_90) filter (where d91_120_next_month is not null) end
{% endmacro %}

{# The twelve latest months that can be followed up. #}
{% macro last_twelve_months() %}
    month >= (select last_day(max(month) - interval 12 month) from {{ ref('fct_loan_month') }})
{% endmacro %}
