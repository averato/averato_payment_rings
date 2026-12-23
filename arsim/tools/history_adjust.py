#!/usr/bin/env python3
"""Divide the model's own drift out of the historical check (docs/HISTORY_FORMAT.md).

Each episode's model path (per mille of its reference month) is divided, month by month, by the same economy's path with
no shocks at all (ars_history "baseline:N"), so that what remains is the effect of the episode's shocks. The fit to the
real path is then recomputed. The raw path is kept as model_raw.

  history_adjust.py <runs.jsonl> <baseline.jsonl> <out.jsonl>
"""
import json, math, sys

KEYS = ["employment", "real_consumption", "prices"]


def corr(xs, ys):
    n = len(xs)
    if n < 3:
        return None
    mx, my = sum(xs) / n, sum(ys) / n
    sxy = sum((x - mx) * (y - my) for x, y in zip(xs, ys))
    sx = math.sqrt(sum((x - mx) ** 2 for x in xs))
    sy = math.sqrt(sum((y - my) ** 2 for y in ys))
    return None if sx * sy == 0 else round(sxy / (sx * sy), 3)


def fit(model, real):
    pairs = [(m, r) for m, r in zip(model, real) if m is not None and r is not None]
    ms, rs = [m for m, _ in pairs], [r for _, r in pairs]
    return {"model_min": min(ms), "real_min": min(rs), "model_max": max(ms), "real_max": max(rs),
            "mean_abs_gap": sum(abs(m - r) for m, r in pairs) // max(1, len(pairs)), "correlation": corr(ms, rs)}


def main():
    runs, base, out = sys.argv[1:4]
    baseline = {r["mode"]: r["model"] for r in map(json.loads, open(base))}
    with open(out, "w") as f:
        for r in map(json.loads, open(runs)):
            b = baseline[r["mode"]]
            adj = {k: [round(1000 * x / b[k][i]) if x is not None and b[k][i] else None for i, x in enumerate(r["model"][k])]
                   for k in KEYS}
            r["model_raw"], r["model"] = r["model"], adj
            r["fit"] = {k: fit(adj[k], r["real"][k]) for k in KEYS}
            r["drift_removed"] = True
            f.write(json.dumps(r) + "\n")


if __name__ == "__main__":
    main()
