#!/usr/bin/env python3
"""Build the historical crisis episodes (2000-2026) from data/history/eurostat.json.

For every month of an episode, relative to its reference month (the last month before the crisis):
  shocks   (fed to the model)  import_price_pct, export_index_pct, credit_limit_pct, consumption_pct
  outcomes (compared, never fed) employment, real_consumption, prices (per mille of the reference month)

Shock rules (fixed before any comparison; see docs/HISTORY_CHECK.md):
  import_price_pct  import unit value index (import price index for the euro area), 3-month average, against the reference
  export_price_pct  export unit value index, 3-month average, against the reference (exports earn more when their
                    prices rise, as imports cost more when theirs do)
  export_index_pct  export volume index, 3-month average, against the reference, at most 120 (one-off items);
                    euro area: the EU's exports outside the EU (its own are not published); import unit values likewise
  credit_limit_pct  external credit available: 100 at a long-term spread over Germany of 1 pp or less, 0 at 6 pp or more
  consumption_pct   100 + austerity + electricity + lockdown, where
                      austerity   = nominal cuts in public employees' pay (4-quarter sum against the reference year),
                                    times the pay bill's share of GDP / 0.65 (household consumption's share of GDP);
                                    only cuts count
                      electricity = -4 % x the rise of the electricity consumer price index (its budget share)
                      lockdown    = the public lockdown calendar (LOCKDOWN below), an assumption from the public record
Outcome rules:
  employment        (100 - unemployment rate) against the reference
  real_consumption  retail trade volume, 3-month average, against the reference
  prices            consumer price index (HICP) against the reference
"""
import json, sys

EPISODES = [
    # id, geo, reference month, last month, title
    ("dotcom_ea", "EA21", "2001-03", "2003-12", "Dot-com slowdown, euro area"),
    ("gfc_bg", "BG", "2008-08", "2010-12", "Global financial crisis, Bulgaria"),
    ("gfc_ea", "EA21", "2008-08", "2010-12", "Global financial crisis, euro area"),
    ("debt_el", "EL", "2009-12", "2013-12", "Sovereign debt crisis and austerity, Greece"),
    ("bailin_cy", "CY", "2012-12", "2014-12", "Banking crisis and bail-in, Cyprus"),
    ("ktb_bg", "BG", "2014-05", "2015-06", "Corporate Commercial Bank failure, Bulgaria (control: a small shock)"),
    ("covid_bg", "BG", "2020-02", "2021-06", "COVID-19, Bulgaria"),
    ("covid_ea", "EA21", "2020-02", "2021-06", "COVID-19, euro area"),
    ("energy_bg", "BG", "2021-06", "2023-12", "Energy and inflation crisis, Bulgaria"),
    ("energy_ea", "EA21", "2021-06", "2023-12", "Energy and inflation crisis, euro area"),
]

# consumption allowed by lockdowns (%), from the public calendar of emergency measures
LOCKDOWN = {
    "BG": {"2020-03": 85, "2020-04": 80, "2020-05": 90, "2020-06": 95, "2020-11": 95, "2020-12": 90, "2021-01": 90,
           "2021-02": 95, "2021-03": 95, "2021-04": 90},
    "EA21": {"2020-03": 85, "2020-04": 75, "2020-05": 85, "2020-06": 95, "2020-11": 92, "2020-12": 92, "2021-01": 90,
             "2021-02": 90, "2021-03": 92, "2021-04": 92, "2021-05": 95},
}
ELECTRICITY_SHARE = 0.04
EXPORT_CAP = 120  # one-off items (ships, aircraft) make small economies' export volumes jump; gains above +20 % are cut
CONSUMPTION_SHARE_GDP = 0.65


def months(a, b):
    y, m = int(a[:4]), int(a[5:])
    out = []
    while f"{y}-{m:02d}" <= b:
        out.append(f"{y}-{m:02d}")
        m += 1
        if m == 13:
            y, m = y + 1, 1
    return out


def prev(mo, k=1):
    y, m = int(mo[:4]), int(mo[5:]) - k
    while m < 1:
        y, m = y - 1, m + 12
    return f"{y}-{m:02d}"


def avg3(s, mo):
    vs = [s[x] for x in (mo, prev(mo), prev(mo, 2)) if x in s]
    return sum(vs) / len(vs) if vs else None


def quarter(mo):
    return f"{mo[:4]}-Q{(int(mo[5:]) - 1) // 3 + 1}"


def pay4(s, mo):
    """The public pay bill over the four quarters up to the last complete one before mo."""
    q = quarter(mo)
    y, n = int(q[:4]), int(q[-1])
    qs = []
    for _ in range(4):
        n -= 1
        if n == 0:
            y, n = y - 1, 4
        qs.append(f"{y}-Q{n}")
    vs = [s.get(x) for x in qs]
    return sum(vs) if all(v is not None for v in vs) else None


def episode(series, geo, ref, last):
    S = series[geo]
    de = series["DE"]["long_rate_pct"]
    imp = S["import_unit_value"] if S["import_unit_value"] else S["import_prices"]
    exp_ = S["export_volume"]
    pay, pay_share = S["public_pay_mio_eur"], S["public_pay_pct_gdp"]
    ref_pay = pay4(pay, ref)
    q = quarter(ref)
    share_vals = [v for k, v in pay_share.items() if k <= q][-4:]
    ref_share = sum(share_vals) / len(share_vals) / 100 if share_vals else 0.1
    rows = []
    for mo in months(ref, last):
        r = {"month": mo}
        a, b = avg3(imp, mo), avg3(imp, ref)
        r["import_price_pct"] = round(100 * a / b) if a and b else 100
        a, b = avg3(exp_, mo), avg3(exp_, ref)
        r["export_index_pct"] = min(EXPORT_CAP, round(100 * a / b)) if a and b else 100
        a, b = avg3(S.get("export_unit_value", {}), mo), avg3(S.get("export_unit_value", {}), ref)
        r["export_price_pct"] = round(100 * a / b) if a and b else 100
        lr = S["long_rate_pct"].get(mo)
        spread = (lr - de[mo]) if lr is not None and mo in de else 0.0
        r["spread_pp"] = round(spread, 2)
        r["credit_limit_pct"] = int(max(0, min(100, round(100 - (spread - 1) * 20))))
        p = pay4(pay, mo)
        aust = min(0.0, (p / ref_pay - 1)) * ref_share / CONSUMPTION_SHARE_GDP * 100 if p and ref_pay else 0.0
        el, el0 = S["hicp_electricity"].get(mo), S["hicp_electricity"].get(ref)
        elec = -ELECTRICITY_SHARE * (el / el0 - 1) * 100 if el and el0 else 0.0
        lock = LOCKDOWN.get(geo, {}).get(mo, 100) - 100
        r["austerity_pct"], r["electricity_pct"], r["lockdown_pct"] = round(aust, 1), round(elec, 1), lock
        r["consumption_pct"] = int(max(50, min(100, round(100 + aust + min(0.0, elec) + lock))))
        u, u0 = S["unemployment_pct"].get(mo), S["unemployment_pct"].get(ref)
        r["employment"] = round(1000 * (100 - u) / (100 - u0)) if u is not None and u0 is not None else None
        a, b = avg3(S["retail_volume"], mo), avg3(S["retail_volume"], ref)
        r["real_consumption"] = round(1000 * a / b) if a and b else None
        h, h0 = S["hicp_all"].get(mo), S["hicp_all"].get(ref)
        r["prices"] = round(1000 * h / h0) if h and h0 else None
        rows.append(r)
    return rows


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else "data/history/eurostat.json"
    out = sys.argv[2] if len(sys.argv) > 2 else "data/history/episodes.json"
    d = json.load(open(src))
    eps = [{"id": i, "geo": g, "reference": a, "last": b, "title": t, "months": episode(d["series"], g, a, b)}
           for i, g, a, b, t in EPISODES]
    json.dump({"format": "arsim.history/1", "source": d["source"], "retrieved": d["retrieved"],
               "rules": __doc__.split("\n", 2)[2], "episodes": eps}, open(out, "w"), indent=1)
    for e in eps:
        ms = e["months"]
        mn = lambda k: min((m[k] for m in ms if m[k] is not None), default=None)
        mx = lambda k: max((m[k] for m in ms if m[k] is not None), default=None)
        print(f"{e['id']:10} {len(ms):3} mo | shocks: import {mn('import_price_pct')}-{mx('import_price_pct')} "
              f"export {mn('export_index_pct')}-{mx('export_index_pct')} credit min {mn('credit_limit_pct')} "
              f"consumption min {mn('consumption_pct')} | real: empl min {mn('employment')} cons min {mn('real_consumption')} "
              f"prices max {mx('prices')}")


if __name__ == "__main__":
    main()
