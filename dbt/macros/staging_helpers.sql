{% macro clean_text(expression) -%}
    nullif(btrim({{ expression }}), '')
{%- endmacro %}

{% macro normalize_code(expression) -%}
    upper({{ clean_text(expression) }})
{%- endmacro %}

{% macro required_dedupe_key(expression) -%}
    coalesce(
        {{ clean_text(expression) }},
        concat('__missing__:', _load_id, ':', _source_row_number::text)
    )
{%- endmacro %}

{% macro safe_numeric(expression) -%}
    case
        when {{ clean_text(expression) }} ~ '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$'
            then {{ clean_text(expression) }}::numeric
        else null
    end
{%- endmacro %}

{% macro safe_integer(expression) -%}
    case
        when {{ clean_text(expression) }} ~ '^[+-]?[0-9]+$'
            and pg_input_is_valid({{ clean_text(expression) }}, 'bigint')
            then {{ clean_text(expression) }}::bigint
        else null
    end
{%- endmacro %}

{% macro safe_date(expression) -%}
    case
        when {{ clean_text(expression) }} ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
            and pg_input_is_valid({{ clean_text(expression) }}, 'date')
            then {{ clean_text(expression) }}::date
        else null
    end
{%- endmacro %}

{% macro safe_timestamptz(expression) -%}
    case
        when {{ clean_text(expression) }} ~
            '^[0-9]{4}-[0-9]{2}-[0-9]{2}[T ][0-9]{2}:[0-9]{2}:[0-9]{2}([.][0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$'
            and pg_input_is_valid({{ clean_text(expression) }}, 'timestamptz')
            then {{ clean_text(expression) }}::timestamptz
        else null
    end
{%- endmacro %}
