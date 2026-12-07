{#
-- {% macro parse_salary(part) -%}
--     {%- if part == 'min' -%}
--         TRY_CAST(
--             REPLACE(
--                 REGEXP_EXTRACT(SPLIT(job_salary, '[–-]')[0], '([0-9][0-9,.]*)', 1),
--                 ',',
--                 ''
--             ) AS DECIMAL(15, 2)
--         ) * CASE UPPER(REGEXP_EXTRACT(SPLIT(job_salary, '[–-]')[0], '[0-9][0-9,.]*([KkMm])', 1))
--             WHEN 'K' THEN 1000
--             WHEN 'M' THEN 1000000
--             ELSE 1
--         END
--     {%- else -%}
--         TRY_CAST(
--             REPLACE(
--                 REGEXP_EXTRACT(ELEMENT_AT(SPLIT(job_salary, '[–-]'), -1), '([0-9][0-9,.]*)', 1),
--                 ',',
--                 ''
--             ) AS DECIMAL(15, 2)
--         ) * CASE UPPER(REGEXP_EXTRACT(ELEMENT_AT(SPLIT(job_salary, '[–-]'), -1), '[0-9][0-9,.]*([KkMm])', 1))
--             WHEN 'K' THEN 1000
--             WHEN 'M' THEN 1000000
--             ELSE 1
--         END
--     {% endif %}
-- {%- endmacro %}
#}

{% macro parse_salary(column_name, part='min', indent=8) -%}
    {%- set pad = ' ' * indent -%}
    {%- if part == 'min' -%}
        {%- set segment = "SPLIT(" ~ column_name ~ ", '[–-]')[0]" -%}
    {%- elif part == 'max' -%}
        {%- set segment = "ELEMENT_AT(SPLIT(" ~ column_name ~ ", '[–-]'), -1)" -%}
    {%- else -%}
        {{ exceptions.raise_compiler_error("Invalid part '" ~ part ~ "' for parse_salary. Use 'min' or 'max'.") }}
    {%- endif -%}  
TRY_CAST(
{{ pad }}    REPLACE(
{{ pad }}        REGEXP_EXTRACT({{ segment }}, '([0-9][0-9,.]*)', 1),
{{ pad }}        ',',
{{ pad }}        ''
{{ pad }}) AS DECIMAL(15, 2)
{{ pad }}) * CASE UPPER(REGEXP_EXTRACT({{ segment }}, '[0-9][0-9,.]*([KkMm])', 1))
{{ pad }}    WHEN 'K' THEN 1000
{{ pad }}    WHEN 'M' THEN 1000000
{{ pad }}    ELSE 1
{{ pad }}END
{%- endmacro %}