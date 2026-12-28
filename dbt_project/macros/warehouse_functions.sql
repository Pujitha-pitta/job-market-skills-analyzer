{#
    Small helpers for the few SQL functions that are spelled differently in
    DuckDB (the free default) and Snowflake. Everything else in the models is
    plain SQL that runs on both. dbt picks the right version via adapter.dispatch.
#}

{# text matches at least one case-insensitive LIKE pattern #}
{% macro ilike_any(text, patterns) -%}
    ({% for p in patterns %}{{ text }} ilike '{{ p }}'{% if not loop.last %} or {% endif %}{% endfor %})
{%- endmacro %}


{# does the text contain a match for the regex? #}
{% macro regex_found(text, pattern) %}{{ return(adapter.dispatch('regex_found')(text, pattern)) }}{% endmacro %}

{% macro snowflake__regex_found(text, pattern) %}(regexp_instr({{ text }}, {{ pattern }}) > 0){% endmacro %}

{% macro duckdb__regex_found(text, pattern) %}regexp_matches({{ text }}, {{ pattern }}){% endmacro %}


{# the n-th match of a regex in the text, or null #}
{% macro regex_nth(text, pattern, n) %}{{ return(adapter.dispatch('regex_nth')(text, pattern, n)) }}{% endmacro %}

{% macro snowflake__regex_nth(text, pattern, n) %}regexp_substr({{ text }}, '{{ pattern }}', 1, {{ n }}){% endmacro %}

{% macro duckdb__regex_nth(text, pattern, n) %}regexp_extract_all({{ text }}, '{{ pattern }}')[{{ n }}]{% endmacro %}


{# "45 000" / "45,000" / "45.000" -> "45000" (one separator per number) #}
{% macro drop_thousand_separator(text) %}{{ return(adapter.dispatch('drop_thousand_separator')(text)) }}{% endmacro %}

{% macro snowflake__drop_thousand_separator(text) %}regexp_replace({{ text }}, '([0-9])[ .,]([0-9]{3})', '\\1\\2'){% endmacro %}

{% macro duckdb__drop_thousand_separator(text) %}regexp_replace({{ text }}, '([0-9])[ .,]([0-9]{3})', '\1\2', 'g'){% endmacro %}


{# collapse repeated whitespace into one space #}
{% macro squash_spaces(text) %}{{ return(adapter.dispatch('squash_spaces')(text)) }}{% endmacro %}

{% macro snowflake__squash_spaces(text) %}regexp_replace({{ text }}, '\\s+', ' '){% endmacro %}

{% macro duckdb__squash_spaces(text) %}regexp_replace({{ text }}, '\s+', ' ', 'g'){% endmacro %}


{# text -> decimal, or null when it is not a number #}
{% macro to_decimal_or_null(text, precision, scale) %}{{ return(adapter.dispatch('to_decimal_or_null')(text, precision, scale)) }}{% endmacro %}

{% macro snowflake__to_decimal_or_null(text, precision, scale) %}try_to_decimal({{ text }}, {{ precision }}, {{ scale }}){% endmacro %}

{% macro duckdb__to_decimal_or_null(text, precision, scale) %}try_cast({{ text }} as decimal({{ precision }}, {{ scale }})){% endmacro %}


{# text in YYYY-MM-DD or DD-MM-YYYY -> date, or null #}
{% macro parse_posted_date(text) %}{{ return(adapter.dispatch('parse_posted_date')(text)) }}{% endmacro %}

{% macro snowflake__parse_posted_date(text) -%}
    coalesce(try_to_date({{ text }}, 'YYYY-MM-DD'), try_to_date({{ text }}, 'DD-MM-YYYY'))
{%- endmacro %}

{% macro duckdb__parse_posted_date(text) -%}
    try_strptime({{ text }}, ['%Y-%m-%d', '%d-%m-%Y'])::date
{%- endmacro %}


{# join each row to its own value + a "total" label: gives <name>.value #}
{% macro value_or_total(column, total_label, name) %}{{ return(adapter.dispatch('value_or_total')(column, total_label, name)) }}{% endmacro %}

{% macro snowflake__value_or_total(column, total_label, name) -%}
    lateral flatten(input => array_construct({{ column }}, '{{ total_label }}')) {{ name }}
{%- endmacro %}

{% macro duckdb__value_or_total(column, total_label, name) -%}
    lateral (select unnest([{{ column }}, '{{ total_label }}']) as value) {{ name }}
{%- endmacro %}
