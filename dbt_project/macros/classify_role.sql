{#
    Map a messy job title ("Sr. Data Engineer II", "Systemutvecklare", "IT-tekniker" ...)
    to a clean role family. English and Swedish titles.
    Order matters: the most specific rules come first.
#}
{% macro classify_role(title) %}
    case
        when {{ title }} ilike '%analytics engineer%'                               then 'Analytics Engineer'
        when {{ ilike_any(title, ['%machine learning%', '%ml engineer%', '%ai engineer%', '%ai-utvecklare%',
                                    '%ai-ingenjör%', '%ai developer%', '%mlops%']) }}     then 'ML Engineer'
        when {{ title }} ilike '%data scien%'                                        then 'Data Scientist'
        when {{ ilike_any(title, ['%data engineer%', '%dataingenjör%', '%etl developer%', '%etl-utvecklare%',
                                    '%data platform engineer%']) }}                      then 'Data Engineer'
        when {{ ilike_any(title, ['%data analyst%', '%dataanalytiker%', '%business analyst%', '%bi analyst%',
                                    '%bi developer%', '%bi-utvecklare%', '%bi-analytiker%', '%bi-specialist%',
                                    '%verksamhetsanalytiker%', '%analytiker%']) }}       then 'Data Analyst'
        when {{ ilike_any(title, ['%security%', '%säkerhet%', '%soc analyst%', '%pentest%']) }}
                                                                                     then 'Cyber Security'
        when {{ ilike_any(title, ['%projektledare%', '%project manager%', '%scrum master%', '%product owner%',
                                    '%produktägare%', '%delivery manager%', '%agile coach%']) }}
                                                                                     then 'IT Project Manager'
        when {{ ilike_any(title, ['%arkitekt%', '%architect%']) }}                      then 'Architect'
        when {{ ilike_any(title, ['%ux%', '%ui designer%', '%designer%']) }}             then 'UX / Design'
        when {{ ilike_any(title, ['%embedded%', '%inbyggda%', '%firmware%']) }}         then 'Embedded Developer'
        when {{ ilike_any(title, ['%full stack%', '%full-stack%', '%fullstack%', '%mern%']) }}
                                                                                     then 'Full Stack Developer'
        when {{ ilike_any(title, ['%front%end%', '%react developer%', '%ui developer%', '%webbutvecklare%']) }}
                                                                                     then 'Frontend Developer'
        when {{ ilike_any(title, ['%qa %', '%qa', '%test%', '%sdet%', '%kvalitetssäkr%']) }}
                                                                                     then 'QA / Test Engineer'
        when {{ ilike_any(title, ['%devops%', '%cloud%', '%moln%', '%site reliability%', '%sre%',
                                    '%platform engineer%', '%plattform%']) }}           then 'DevOps / Cloud Engineer'
        when {{ ilike_any(title, ['%it-tekniker%', '%it tekniker%', '%support%', '%nätverk%', '%network%',
                                    '%drift%', '%server%', '%systemadministrat%', '%tekniker%', '%technician%',
                                    '%infrastruktur%', '%infrastructure%', '%helpdesk%', '%servicedesk%',
                                    '%service desk%', '%systemspecialist%']) }}          then 'IT Support & Infrastructure'
        when {{ ilike_any(title, ['%affärsutvecklare%', '%business developer%', '%verksamhetsutvecklare%']) }}
                                                                                     then 'Other'
        when {{ ilike_any(title, ['%backend%', '%back end%', '%back-end%', '%java developer%', '%javautvecklare%',
                                    '%python developer%', '%software engineer%', '%software developer%',
                                    '%systemutvecklare%', '%mjukvaruutvecklare%', '%utvecklare%', '%developer%',
                                    '%programmerare%', '%engineer%', '%ingenjör%']) }}   then 'Backend Developer'
        else 'Other'
    end
{% endmacro %}
