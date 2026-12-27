{{ config(tags=['full_data']) }}
-- Seven figures the regulator reported at the time: within 0.1 (percentage points or trillion pesos), and none may be missing.
select month from {{ ref('published_check') }} where abs(ours - published) > 0.1
union all
select null from {{ ref('published_check') }} having count(*) <> (select count(*) from {{ ref('published_figures') }})
