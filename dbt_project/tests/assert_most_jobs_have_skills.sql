-- Data-quality guard for the skill extractor (e.g. a broken regex in seeds/skills.csv).
-- Fails if too many postings have zero skills detected:
--   sample data: more than 5%   (every synthetic posting names its skills)
--   real ads:    more than 25%  (some real IT ads, e.g. support or project roles,
--                                name no tool at all)

select data_source, share_without_skills
from (
    select data_source, avg(case when skill_count = 0 then 1 else 0 end) as share_without_skills
    from {{ ref('fct_job_postings') }}
    group by data_source
) by_source
where share_without_skills > case when data_source = 'Real' then 0.25 else 0.05 end
