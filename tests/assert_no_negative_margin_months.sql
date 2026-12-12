-- a month with negative gross margin almost always means a data problem (e.g. amounts in paise)
select order_month, gross_margin from {{ ref('mart_monthly_kpis') }} where gross_margin < 0
