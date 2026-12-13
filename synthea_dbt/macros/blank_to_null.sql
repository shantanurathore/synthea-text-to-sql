{#
    Turns empty or whitespace-only strings into NULL.
    The raw loader already writes NULLs today; this guards staging against a
    source or loader change that starts sending '' instead.
#}
{% macro blank_to_null(column_name) -%}
    nullif(trim({{ column_name }}), '')
{%- endmacro %}
