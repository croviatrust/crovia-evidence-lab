# Crovia Evidence Lab

[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg?style=flat-square)](LICENSE)

**Crovia records what AI providers disclose about training data, and the
absence of it, as signed, Bitcoin-anchored facts.** This repository is the
public data plane of the Crovia substrate: hourly exports of observations and
reports, weekly leaderboard snapshots, and the frozen experiments (CEPT,
CRC-1, DSSE, Spider) from which the current registry grew.

It does not accuse, infer intent or judge compliance. It records what can be
observed and verified.

## Inspect a published snapshot

On 1 December 2026 at 17:15 UTC the [sync status](https://github.com/croviatrust/crovia-evidence-lab/blob/fb5bb1a964f5cd2743219131a382b485eeaef006/SYNC_STATUS.json) recorded a sync, but the same Git revision contained three zero-byte files. Open the [registry statistics](https://github.com/croviatrust/crovia-evidence-lab/blob/fb5bb1a964f5cd2743219131a382b485eeaef006/snapshots/registry_stats.json), [Merkle proof](https://github.com/croviatrust/crovia-evidence-lab/blob/fb5bb1a964f5cd2743219131a382b485eeaef006/snapshots/merkle_proof.json), or [recent observations](https://github.com/croviatrust/crovia-evidence-lab/blob/fb5bb1a964f5cd2743219131a382b485eeaef006/snapshots/recent_observations.json) to see the published files without running a tool.

To check another public GitHub revision, download [Evidence Check](tools/evidence-check.html) and open it in a browser. It checks whether the selected files contain populated JSON and lets you save a receipt. Schema and signatures require separate checks.

## What updates, and when

| Path | Cadence | Source |
|---|---|---|
| `open/` (drift, forensic, reports, canon, signal, temporal) | hourly | `sync_from_server.sh` on the production host |
| `snapshots/` (registry state, Merkle root, recent observations) | hourly | same |
| `badges/`, `cep-capsules/` | hourly when changed | same |
| `SYNC_STATUS.json` | hourly | same; `last_sync` is the timestamp to check |
| `leaderboard/<ISO week>/` | weekly (Monday 02:13 UTC) | `weekly_leaderboard.py`; also mirrored at [croviatrust.com/registry/data/leaderboard/](https://croviatrust.com/registry/data/leaderboard/) |

If `last_sync` in `SYNC_STATUS.json` is older than a few hours the sync has
stalled; the sync log on the host is `/var/log/crovia/evidence_lab_sync.log`.
(The sync was stalled from 2026-05-17 to 2026-09-19 by an orphaned
`.git/index.lock`; the backlog was pushed on 2026-09-19.)

## Frozen layers (historical, not updated)

| Path | Last change | What it is |
|---|---|---|
| `cept/` | 2026-01 | Crovia Evidence Presence Test: repeatable observation runs with `reproduce.sh` |
| `CRC-1/` | 2026-01 | Crovia Reproducible Contract v1: deterministic, offline-verifiable evidence contract and demo |
| `dsse/` | 2026-02 | Dynamic Semantic Separation Evidence: datasets, tools and evidence files |
| `spider/` | 2026-02 | Presence/absence observation layer (raw and normalised GitHub presence data) |
| `proofs/` | 2026-01 | Mechanical evidence of state and change (drift proofs) |
| `experiments/` | 2026-03 | `cds/`, `zk_gdna/`: exploratory work |
| `zk_bridge_tests/` | 2026-01 | ZK bridge evidence tests (notes only) |

These directories are kept for reproducibility of past publications. The
live protocol work moved to [crovia-seal](https://github.com/croviatrust/crovia-seal)
(the Seal standard) and [countersign](https://github.com/croviatrust/countersign)
(witnessing and TACET).

## Read archived registry data

If the live API is unavailable, open the [27 November 2026 registry snapshots](https://github.com/croviatrust/crovia-evidence-lab/tree/47344baf12ea3837ff02d4a32bfd6e5cd263979c/snapshots). This historical copy contains registry statistics, a Merkle root and the 20 observations returned by the recent-events endpoint at that revision. See the [recovery receipt](recovery/2026-11-27-registry.json) for the Git blob IDs.

To export the same bytes from a clone that contains the historical commit, choose a new output directory and run:

```sh
python3 tools/recover_registry.py 47344baf12ea3837ff02d4a32bfd6e5cd263979c registry-2026-11-27
```

## Verify what you download

```bash
# Current Merkle root of the AXIOM ledger, as published hourly
curl -s https://croviatrust.com/registry/data/substrate/latest_seal.json

# Registry counters behind snapshots/registry_stats.json
curl -s https://croviatrust.com/api/registry/stats
curl -s https://croviatrust.com/api/registry/merkle
```

Headline figures (LACUNA records, days of documented silence, signed
observations, Bitcoin anchors) are defined in
[CANON.md §4](https://github.com/croviatrust/countersign/blob/main/CANON.md)
and are recomputable from the public data files. Live silence figures come from
TACET (`/registry/data/tacet/latest.json`), not from this archive. Counts in this repository
(`SYNC_STATUS.json`, `snapshots/registry_stats.json`) are raw registry
counters, not the canonical headline figures.

## Crovia surfaces

| Surface | URL |
|---|---|
| TACET (live proofs of absence) | https://croviatrust.com/registry/tacet/ |
| Ledger and registry | https://croviatrust.com/registry/ |
| LACUNA (absence records) | https://croviatrust.com/registry/lacuna/ |
| Crovia Seal: spec, verifier, log | https://croviatrust.com/registry/seal/ |
| Machine-readable index | https://croviatrust.com/llms.txt |
| Canon (source of truth for names, numbers, endpoints) | https://github.com/croviatrust/countersign/blob/main/CANON.md |

Repositories: [crovia-seal](https://github.com/croviatrust/crovia-seal) (the standard) ·
[crovia-core-engine](https://github.com/croviatrust/crovia-core-engine) (the substrate) ·
[countersign](https://github.com/croviatrust/countersign) (witnessing and TACET) ·
[crovia-evidence-lab](https://github.com/croviatrust/crovia-evidence-lab) (this repository: public data) ·
[causari](https://github.com/croviatrust/causari) (sibling product: code provenance).

## Licence

This repository is licensed under Apache 2.0 (`LICENSE`). Exported data files
that carry their own `license` field (for example `CC-BY-4.0` in
`snapshots/global_ranking.json`) state their own terms; attribution is
"Crovia Trust, https://croviatrust.com".

Contact: info@croviatrust.com
