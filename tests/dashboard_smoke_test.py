"""
Opens the dashboard without a browser and checks that it really shows data:
both data sources, several roles, all countries, and with known skills picked.

    python tests/dashboard_smoke_test.py      (after run_pipeline.py)
"""

from pathlib import Path

from streamlit.testing.v1 import AppTest

APP = str(Path(__file__).resolve().parent.parent / "dashboard" / "streamlit_app.py")


def check(at, label):
    assert not at.exception, f"{label}: {at.exception[0].message}"
    assert not at.error, f"{label}: {at.error[0].value}"
    metrics = {m.label: m.value for m in at.metric}
    assert int(metrics["Job postings"].replace(",", "")) > 0, f"{label}: no postings"
    print(f"OK  {label}: {metrics}")
    return metrics


def widget(items, label):
    return next(w for w in items if w.label == label)


at = AppTest.from_file(APP, default_timeout=120).run()
m = check(at, "Real ads, default role")
assert "kr / month" in m["Median salary"], "official SCB salary is missing"

at.multiselect(key="known_skills").set_value(["SQL", "Python"]).run()
m = check(at, "Real ads, knows SQL + Python")
assert "Jobs just 1 skill away" in m, "job matching is missing"

for role in ["Data Analyst", "Backend Developer"]:
    widget(at.selectbox, "Target role").set_value(role).run()
    check(at, f"Real ads, {role}")

at = AppTest.from_file(APP, default_timeout=120).run()
at.sidebar.radio[0].set_value(at.sidebar.radio[0].options[1]).run()
m = check(at, "Sample data, Sweden")
assert "SEK / month" in m["Median salary"], "sample salary is missing"
for country in ["India", "All countries"]:
    widget(at.selectbox, "Country").set_value(country).run()
    check(at, f"Sample data, {country}")

print("Dashboard works.")
