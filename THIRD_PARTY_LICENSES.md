# Third-party software and data

| Name | Version | Licence | Where used | Copyleft? |
|---|---|---|---|---|
| PQCF (`pq`, quanterall/pqcf) | 1.4.0 (commit `8bc04c6`) | Apache-2.0 | arsim: tasks, provenance, exact mathematics | no |
| eAgent swarm engine (`ese`, quanterall/eagent-swarm-engine) | 0.7.0 (commit `a844ade`) | Apache-2.0 | arsim: entities and the simulation clock (`ars_swarm`) | no |
| PropEr (`proper`) | 1.4.0 | GPL-3.0-or-later | **tests only** (property tests, rebar3 `test` profile); not part of any build or release | yes, but only for running the tests |
| Erlang/OTP | 27 | Apache-2.0 | runtime (`json`, `httpc`, `crypto`) | no |
| Python 3 | 3.x | PSF-2.0 | `sizing/sizing.py` (standard library only) | no |
| Google Fonts: Barlow Semi Condensed, IBM Plex Sans, IBM Plex Mono | (loaded by `viz/index.html`) | SIL Open Font License 1.1 | the visualisation page's typefaces, loaded from fonts.googleapis.com | no (fonts only) |
| Eurostat data | retrieved 12 Dec 2026 | Eurostat reuse policy (free reuse with acknowledgement) | `arsim/data/history/eurostat.json` and the episodes built on it | no |
