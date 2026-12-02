#!/usr/bin/env bash
# ============================================================================
# sync_from_server.sh — Auto-push fresh evidence to GitHub
# Runs hourly on Hetzner, triggered after autonomous_observer completes
#
# What it syncs:
#   open/         → observations, drift, forensic, reports
#   snapshots/    → latest registry state (JSON)
#   badges/       → SVG trust badges
#   cep-capsules/ → cryptographic evidence packages
#
# Requires: GITHUB_TOKEN in /etc/crovia/tpr.env
# ============================================================================
set -eu

EVIDENCE_LAB="/opt/crovia/repos/crovia-evidence-lab"
HF_DATASET="/opt/crovia/hf_datasets/global-ai-training-omissions"
PRO_ENGINE="/opt/crovia/CROVIA_DEV/crovia-pro-engine"
LOG="/var/log/crovia/evidence_lab_sync.log"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

log() { echo "[${TIMESTAMP}] $*" >> "${LOG}"; }

log "=== EVIDENCE LAB SYNC START ==="

# Load env
set -a; source /etc/crovia/tpr.env 2>/dev/null || true; set +a

# Ensure repo exists
if [ ! -d "${EVIDENCE_LAB}/.git" ]; then
    log "ERROR: evidence-lab repo not found at ${EVIDENCE_LAB}"
    exit 1
fi

cd "${EVIDENCE_LAB}"

# Pull latest to avoid conflicts
git pull --rebase --autostash origin main >> "${LOG}" 2>&1 || true

# ---- Sync open/ data ----
mkdir -p open/{drift,forensic,reports,canon,signal,temporal}

# Drift snapshots
cp -f "${HF_DATASET}/open/drift/"*.jsonl open/drift/ 2>/dev/null || true

# Forensic receipts
cp -f "${HF_DATASET}/open/forensic/"*.jsonl open/forensic/ 2>/dev/null || true
cp -f "${HF_DATASET}/open/forensic/"*.json open/forensic/ 2>/dev/null || true

# Reports
cp -f "${HF_DATASET}/open/reports/"*.json open/reports/ 2>/dev/null || true
cp -f "${HF_DATASET}/open/reports/"*.md open/reports/ 2>/dev/null || true

# Canon watchlist
cp -f "${HF_DATASET}/open/canon/"*.jsonl open/canon/ 2>/dev/null || true

# Signal
cp -f "${HF_DATASET}/open/signal/"*.jsonl open/signal/ 2>/dev/null || true

# Temporal
cp -f "${HF_DATASET}/open/temporal/"*.jsonl open/temporal/ 2>/dev/null || true

# ---- Sync snapshots ----
mkdir -p snapshots
# Stage the three registry responses before replacing any published snapshot.
snapshot_stage=$(mktemp -d snapshots/.registry-XXXXXX)
trap 'rm -rf -- "${snapshot_stage}"' EXIT
fetch_snapshot() {
    local endpoint=$1 filename=$2 base
    for base in http://127.0.0.1:8080 http://localhost:8000; do
        if curl -fsS --max-time 30 "${base}/api/registry/${endpoint}" -o "${snapshot_stage}/${filename}" &&
            python3 -c 'import json, sys
with open(sys.argv[1]) as source:
    value = json.load(source)
endpoint = sys.argv[2]
valid = isinstance(value, dict)
if valid and endpoint == "stats":
    valid = all(type(value.get(k)) is int and value[k] >= 0
                for k in ("total_observations", "unique_targets"))
elif valid and endpoint == "merkle":
    import re
    valid = re.fullmatch(r"[a-fA-F0-9]{64}", str(value.get("merkle_root", ""))) is not None
elif endpoint == "recent":
    rows = value.get("observations") if valid else value
    valid = isinstance(rows, list)
sys.exit(0 if valid else 1)' "${snapshot_stage}/${filename}" "${endpoint}"; then
            return 0
        fi
    done
    log "Registry snapshot unavailable: ${endpoint}; skipping publication"
    return 1
}
fetch_snapshot stats registry_stats.json
fetch_snapshot merkle merkle_proof.json
fetch_snapshot recent recent_observations.json
mv -- "${snapshot_stage}"/*.json snapshots/

# Global ranking
cp -f "${HF_DATASET}/global_ranking.json" snapshots/ 2>/dev/null || true
cp -f "${HF_DATASET}/snapshot_latest.json" snapshots/ 2>/dev/null || true

# ---- Sync badges ----
mkdir -p badges
cp -f "${HF_DATASET}/badges/"*.svg badges/ 2>/dev/null || true

# ---- Sync CEP capsules ----
mkdir -p cep-capsules
cp -f "${HF_DATASET}/cep-capsules/"*.json cep-capsules/ 2>/dev/null || true

# ---- Generate summary ----
OBS_COUNT=$(python3 -c "
import json, sys
try:
    d = json.load(open('snapshots/registry_stats.json'))
    print(d.get('total_observations', '?'))
except: print('?')
" 2>/dev/null || echo "?")

TARGETS_COUNT=$(python3 -c "
import json, sys
try:
    d = json.load(open('snapshots/registry_stats.json'))
    print(d.get('unique_targets', '?'))
except: print('?')
" 2>/dev/null || echo "?")

# Update sync timestamp
cat > SYNC_STATUS.json << EOF
{
  "last_sync": "${TIMESTAMP}",
  "total_observations": "${OBS_COUNT}",
  "unique_targets": "${TARGETS_COUNT}",
  "source": "hetzner_observer",
  "sync_method": "auto_hourly"
}
EOF

log "Synced: ${OBS_COUNT} observations, ${TARGETS_COUNT} targets"

# ---- Commit and push ----
git add -A
if git diff --cached --quiet; then
    log "No changes to push"
else
    git commit -m "auto-sync: ${OBS_COUNT} obs, ${TARGETS_COUNT} targets [${TIMESTAMP}]" >> "${LOG}" 2>&1
    git push origin main >> "${LOG}" 2>&1
    log "Pushed to GitHub"
fi

log "=== EVIDENCE LAB SYNC DONE ==="
