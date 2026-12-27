-- One row per lender, loan type and month, in English. The source repeats every total as subtotal lines; only the total line (5) is kept.
select
    fecha_corte::date as month,
    tipo_entidad || '-' || codigo_entidad as lender_id,
    tipo_entidad as lender_group,
    nombreentidad as lender_name,
    unicap as loan_type_id,
    _1_saldo_de_la_cartera_a as balance,
    _2_vigente as not_late,                    -- up to 30 days late still counts as "not late" in the source
    _3_vencida_1_2_meses as d31_60,
    _4_vencida_2_3_meses as d61_90,
    _6_vencida_3_4_meses as d91_120,           -- microcredit only
    _8_vencida_3_6_meses as d91_180,           -- consumer and business
    _7_vencida_de_4_meses as over_120,         -- microcredit only
    _9_vencida_6_meses as over_180,            -- consumer only
    _5_vencida_1_3_meses as d31_90,            -- business
    _10_vencida_1_4_meses as d31_120,          -- housing
    _11_vencida_4_6_meses as d121_180,         -- housing
    _12_vencida_6_12_meses as d181_360,        -- business and housing
    _13_vencida_12_18_meses as d361_540,       -- housing
    _14_vencida_12_meses as over_360,          -- business
    _15_vencida_18_meses as over_540,          -- housing
    _16_n_mero_de_clientes_mora as late_customers,
    _18_calificaci_n_de_riesgo + _20_calificaci_n_de_riesgo + _22_calificaci_n_de_riesgo
        + _24_calificaci_n_de_riesgo + _26_calificaci_n_de_riesgo as balance_by_rating
from read_parquet('{{ var("loan_file") }}')
{% if not var("keep_subtotals") %}
where renglon = 5
{% endif %}
