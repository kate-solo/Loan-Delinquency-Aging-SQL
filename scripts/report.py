"""Exports results from the dbt database, draws the chart and fills README.md from README.template.md."""
import csv, json, os
import duckdb
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

con = duckdb.connect(os.environ.get("AGING_DB", "aging.duckdb"), read_only=True)


def rows(sql):
    cur = con.execute(sql)
    return [dict(zip([c[0] for c in cur.description], r)) for r in cur.fetchall()]


book = {r["loan_type"]: r for r in rows("from late_share_vs_roll_rate order by late_share")}
years = rows("from payroll_vs_car_by_year order by year")
lenders = rows("from payroll_vs_car_same_lender order by pair_no")
trend = rows("from roll_rate_by_year order by year")
calls = {r["loan_type"]: r for r in rows("from call_list order by expected_past_90 desc")}
guess = rows("from forecast_check order by loan_type")
published = rows("select * exclude (month), month::varchar as month from published_check order by month")
size = rows("select count(distinct month) as months, min(month)::varchar as first_month, max(month)::varchar as last_month, count(*) as rows, "
            "count(distinct lender_id) as lenders from fct_loan_month")[0]
size["balance_now"] = rows("select sum(balance) as b from fct_loan_month where month = (select max(month) from fct_loan_month)")[0]["b"]
summary = {"size": size, "loan_types": list(book.values()), "payroll_vs_car_by_year": years, "payroll_vs_car_same_lender": lenders,
           "roll_rate_by_year": trend, "call_list": list(calls.values()), "forecast_check": guess, "published_check": published}
os.makedirs("results", exist_ok=True)
json.dump(summary, open("results/summary.json", "w"), indent=2)

for name, data in {"late_share_vs_roll_rate": list(book.values()), "call_list": list(calls.values()), "roll_rate_by_year": trend}.items():
    with open(f"results/{name}.csv", "w", newline="") as f:
        w = csv.DictWriter(f, data[0].keys())
        w.writeheader()
        w.writerows({k: round(v, 4) if isinstance(v, float) and v < 10 else round(v) if isinstance(v, float) else v for k, v in r.items()} for r in data)

# Chart: the same loan types, once by how often they are late and once by how much late money keeps sliding
INK, SOFT, BASE, BLUE, GREY = "#191919", "#666666", "#c2c2c2", "#257de0", "#c9ccd1"
plt.rcParams.update({"font.family": ["Helvetica Neue", "Arial", "DejaVu Sans"], "font.size": 12, "text.color": INK})
fig, axes = plt.subplots(1, 2, figsize=(10, 5.2), dpi=160, sharey=True)
names = list(book)
for ax, key, title, digits, top in ((axes[0], "late_share", "How much is late?", 1, 22), (axes[1], "roll_30_to_60", "Once late, how much gets worse?", 0, 100)):
    values = [100 * book[n][key] for n in names]
    ax.barh(names, values, height=0.56, color=[BLUE if n in ("Payroll loan", "Car loan") else GREY for n in names])
    for i, v in enumerate(values):
        ax.text(v + top * 0.015, i, f"{v:.{digits}f}%", va="center", weight="bold" if names[i] in ("Payroll loan", "Car loan") else "normal")
    ax.set_xlim(0, top); ax.set_xticks([])
    ax.set_title(title, loc="left", size=13, weight="bold", pad=22)
    ax.tick_params(length=0, colors=INK)
    for s in ("top", "right", "bottom"):
        ax.spines[s].set_visible(False)
    ax.spines["left"].set_color(BASE)
axes[0].text(0, 1.03, "Share of the balance more than 30 days late", color=SOFT, transform=axes[0].transAxes, size=11)
axes[1].text(0, 1.03, "31-60 day money that is 61-90 days late a month later", color=SOFT, transform=axes[1].transAxes, size=11)
fig.text(0.02, 0.965, "Payroll loans are rarely late, but most of the late money gets worse. Car loans are the opposite.", size=15, weight="bold", va="top")
fig.text(0.02, 0.02, "Average of the last 12 months. Source: Superintendencia Financiera de Colombia, datos.gov.co (CC BY-SA 4.0). Own calculation.", color=SOFT, size=10)
fig.subplots_adjust(left=0.165, right=0.975, top=0.80, bottom=0.075, wspace=0.10)
fig.savefig("results/late_share_vs_roll_rate.png")

if not os.environ.get("SKIP_README"):
    p = lambda v, d=0: f"{100 * v:.{d}f}%"
    bn = lambda v: f"{v / 1e9:,.0f}"
    pay, car, micro = book["Payroll loan"], book["Car loan"], book["Microcredit, small"]
    month = lambda s: con.execute(f"select strftime(date '{s}', '%B %Y')").fetchone()[0]
    better = [g for g in guess if g["error_roll_rate"] < g["error_same_as_now"]]
    values = {
        "pay_roll": p(pay["roll_30_to_60"]), "car_roll": p(car["roll_30_to_60"]), "pay_late": p(pay["late_share"], 1), "car_late": p(car["late_share"], 1),
        "pay_now": bn(calls["Payroll loan"]["d31_60_now"]), "car_now": bn(calls["Car loan"]["d31_60_now"]),
        "pay_past": bn(calls["Payroll loan"]["expected_past_90"]), "car_past": bn(calls["Car loan"]["expected_past_90"]),
        "times": f"{calls['Payroll loan']['expected_past_90'] / calls['Car loan']['expected_past_90']:.1f}",
        "micro_late": p(micro["late_share"], 1), "micro_roll": p(micro["roll_30_to_60"]), "last_month": month(size["last_month"]),
        "first_month": month(size["first_month"]), "months": size["months"], "lenders": size["lenders"],
        "years": len(years), "years_true": sum(y["payroll_roll"] > y["car_roll"] for y in years),
        "pairs": len(lenders), "pairs_true": sum(x["payroll_roll"] > x["car_roll"] for x in lenders),
        "roll_first": p(trend[0]["roll"]), "roll_last": p(trend[-1]["roll"]), "roll_same_mix": p(trend[-1]["roll_same_mix"]),
        "late_first": p(trend[0]["late_share"], 1), "late_last": p(trend[-1]["late_share"], 1), "year_first": trend[0]["year"], "year_last": trend[-1]["year"],
        "gap_first": f"{100 * (years[0]['payroll_roll'] - years[0]['car_roll']):.0f}", "gap_last": f"{100 * (years[-1]['payroll_roll'] - years[-1]['car_roll']):.0f}",
        "err_min": p(min(g["error_roll_rate"] for g in guess), 1), "err_max": p(max(g["error_roll_rate"] for g in guess), 1),
        "naive_min": p(min(g["error_same_as_now"] for g in guess), 1), "naive_max": p(max(g["error_same_as_now"] for g in guess), 1),
        "better": len(better), "types": len(guess), "car_wins": p(next(g["roll_rate_wins"] for g in guess if g["loan_type"] == "Car loan")),
        "published": len(published), "published_gap": f"{max(abs(x['ours'] - x['published']) for x in published):.2f}",
        "aging_table": "\n".join(f"| {n} | {p(book[n]['late_share'], 1)} | {p(book[n]['roll_30_to_60'])} | {p(book[n]['roll_60_to_90'])} | "
                                 f"{bn(calls[n]['d31_60_now'])} | {bn(calls[n]['expected_past_90'])} |" for n in calls),
    }
    text = open("README.template.md").read()
    for k, v in values.items():
        text = text.replace("{{" + k + "}}", str(v))
    assert "{{" not in text, "unfilled number in README"
    open("README.md", "w").write(text)
print("results written")
