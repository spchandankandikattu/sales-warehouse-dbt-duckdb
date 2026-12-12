-- a few payments were recorded in paise by the old payment gateway
{% macro normalise_amount(amount_col, unit_col) -%}
    case when {{ unit_col }} = 'paise' then {{ amount_col }} / 100.0 else {{ amount_col }} end
{%- endmacro %}
