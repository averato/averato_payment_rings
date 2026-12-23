#!/usr/bin/env python3
"""Fetch the Eurostat monthly series used to check arsim against the crises of 2000-2026.

Writes data/history/eurostat.json: {"retrieved", "source", "series": {geo: {name: {"YYYY-MM": value}}}, "queries": {...}}.
Inputs (shocks) and outcomes are kept apart: a check feeds the model only the shocks and compares the outcomes.
"""
import json, sys, time, urllib.request, datetime

BASE = "https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/"
GEOS = ["BG", "EL", "CY", "EA21"]

# name -> (role, dataset, filters); {g} is the geo
SERIES = {
    # outcomes
    "unemployment_pct":  ("outcome", "une_rt_m", "geo={g}&sex=T&age=TOTAL&unit=PC_ACT&s_adj=SA"),
    "retail_volume":     ("outcome", "sts_trtu_m", "geo={g}&indic_bt=VOL_SLS&nace_r2=G47&s_adj=SCA&unit=I21"),
    "industry_volume":   ("outcome", "sts_inpr_m", "geo={g}&indic_bt=PRD&nace_r2=B-D&s_adj=SCA&unit=I21"),
    "hicp_all":          ("outcome", "prc_hicp_midx", "geo={g}&coicop=CP00&unit=I15"),
    "hicp_food":         ("outcome", "prc_hicp_midx", "geo={g}&coicop=CP01&unit=I15"),
    # shocks
    "hicp_electricity":  ("shock", "prc_hicp_midx", "geo={g}&coicop=CP0451&unit=I15"),
    "export_volume":     ("shock", "ei_eteu27_2020_m", "geo={g}&stk_flow=EXP&unit=IVOL-SA&partner=WORLD&indic=ET-T"),
    "import_unit_value": ("shock", "ei_eteu27_2020_m", "geo={g}&stk_flow=IMP&unit=IVU-NSA&partner=WORLD&indic=ET-T"),
    "export_unit_value": ("shock", "ei_eteu27_2020_m", "geo={g}&stk_flow=EXP&unit=IVU-NSA&partner=WORLD&indic=ET-T"),
    "import_prices":     ("shock", "sts_inpi_m", "geo={g}&indic_bt=PRC_IMP&cpa2_1=CPA_B-D&unit=I21&s_adj=NSA"),
    "long_rate_pct":     ("shock", "irt_lt_mcby_m", "geo={g}&int_rt=MCBY"),
    # public employees' pay (% of GDP, quarterly): the measured part of austerity (discretionary pay cuts)
    "public_pay_mio_eur": ("shock", "gov_10q_ggnfa", "geo={g}&sector=S13&unit=MIO_EUR&s_adj=NSA&na_item=D1PAY"),
    "public_pay_pct_gdp": ("shock", "gov_10q_ggnfa", "geo={g}&sector=S13&unit=PC_GDP&s_adj=NSA&na_item=D1PAY"),
}
# the euro area's trade is not published as such: the EU's trade outside the EU stands in for it
PROXY = {"EA21": {"export_volume": "geo=EU27_2020&stk_flow=EXP&unit=IVOL-SA&partner=EXT_EU27_2020&indic=ET-T",
                  "import_unit_value": "geo=EU27_2020&stk_flow=IMP&unit=IVU-NSA&partner=EXT_EU27_2020&indic=ET-T",
                  "export_unit_value": "geo=EU27_2020&stk_flow=EXP&unit=IVU-NSA&partner=EXT_EU27_2020&indic=ET-T"}}
FALLBACK = {"EA21": ["EA20", "EA19", "EA"]}
EXTRA = [("DE", "long_rate_pct")]  # the reference rate for credit stress (spread over Germany)

def fetch(dataset, query):
    url = BASE + dataset + "?" + query
    for attempt in range(6):
        with urllib.request.urlopen(url, timeout=120) as r:
            d = json.load(r)
        if "error" not in d:
            break
        if "ASYNCHRONOUS" in str(d["error"]):
            time.sleep(20); continue
        return url, {}
    else:
        return url, {}
    tm = d["dimension"]["time"]["category"]["index"]
    inv = {v: k for k, v in tm.items()}
    n = d["size"][-1]
    # quarterly series ("2010-Q1") are kept by quarter  # time is the last dimension; other dimensions are fixed to one value
    return url, {inv[int(k) % n]: v for k, v in d["value"].items()}

def main():
    out = {"retrieved": datetime.date.today().isoformat(), "source": "Eurostat dissemination API 1.0",
           "roles": {k: v[0] for k, v in SERIES.items()}, "series": {}, "queries": {}}
    jobs = [(g, k) for g in GEOS for k in SERIES] + EXTRA
    for g, k in jobs:
        _, ds, q = SERIES[k]
        url, vals = fetch(ds, q.format(g=g))
        if not vals and g in PROXY and k in PROXY[g]:
            url, vals = fetch(ds, PROXY[g][k])
        for alt in FALLBACK.get(g, []):  # euro-area aggregates are published under several codes
            if vals:
                break
            url, vals = fetch(ds, q.format(g=alt))
        out["series"].setdefault(g, {})[k] = dict(sorted(vals.items()))
        out["queries"][f"{g}/{k}"] = url
        print(f"{g:5} {k:18} {len(vals):4} values", file=sys.stderr)
    path = sys.argv[1] if len(sys.argv) > 1 else "data/history/eurostat.json"
    json.dump(out, open(path, "w"), indent=0, sort_keys=True)

if __name__ == "__main__":
    main()
