{#
    Turn a raw salary string into a YEARLY amount in the posting's own currency.
    position = 1 -> lower bound, 2 -> upper bound

    Handles (examples from the raw data):
        '6-10 LPA'                         India, lakhs per annum
        '₹ 6,00,000 - 10,00,000 PA'        India, Indian digit grouping
        '45 000 - 55 000 kr/mån'           Sweden, monthly, space grouping
        'SEK 45,000-55,000 per month'      monthly, comma grouping
        'DKK 45.000 - 52.000 pr. måned'    Denmark, monthly, dot grouping
        '60.000 - 75.000 € p.a.'           Germany, yearly, dot grouping
        '£50k - £65k' / '$110K-$140K'      thousands written as k
        'Not disclosed' / 'Competitive' / 'Kollektivavtal'  -> null
#}
{% macro parse_salary_yearly(salary_text, position) %}
    case
        when {{ salary_text }} is null
          or {{ ilike_any(salary_text, ['%not disclosed%', '%competitive%', '%kollektivavtal%',
                                          '%överenskommelse%', '%negotiable%']) }}
            then null

        when {{ salary_text }} ilike '%lpa%'
            then {{ to_decimal_or_null(regex_nth(salary_text, '[0-9.]+', position), 10, 2) }} * 100000

        when {{ salary_text }} like '%₹%'
            then {{ to_decimal_or_null(regex_nth("replace(" ~ salary_text ~ ", ',', '')", '[0-9]+', position), 14, 0) }}

        else
            -- remove thousand separators (space, dot or comma before 3 digits), twice for millions
            {{ to_decimal_or_null(regex_nth(
                drop_thousand_separator(drop_thousand_separator(salary_text)),
                '[0-9]+', position), 14, 0) }}
            * case when {{ regex_found(salary_text, "'[0-9][kK]'") }} then 1000 else 1 end            -- '£50k'
            * case when {{ ilike_any(salary_text, ['%month%', '%mån%', '%/mo%']) }} then 12 else 1 end            -- monthly -> yearly
    end
{% endmacro %}
