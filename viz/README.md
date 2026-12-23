# Rings in Motion — the process view

An animated replay of simulated economies: every payment between households, firms, producers, AI agents and investors
in the Consumer (CT), Agent (AT) and Investment (IT) Rings, separately or together, played at 1 hour, 1 day, 1 week or
1 month per second. Simulation output only.

- `index.html` is the page. It loads one replay file (`arsim.replay/1`) at a time from the same folder.
- The replays come from `ars_swarm:run_replay/3` (individual participants on eSE). With `replay => individual`, every payment
  between participants is recorded; otherwise group flows are recorded. Write them with `ars_swarm_replay:write/4`.
- `replay_run.erl` with `jobs.txt` regenerates the published set (about 10 minutes, four runs in parallel). The published
  replays are in `results/2026-12-11/replays/` and listed in `results/index.json`; the format is `docs/REPLAY_FORMAT.md`.
  To view them locally, copy them next to `index.html` and serve the folder (for example `python3 -m http.server`).

Times of day are for display: the Ledger settles once per simulated day, and each payment is shown at the time its kind
has in a real day (`ars_swarm_ledger:minute/1`).
