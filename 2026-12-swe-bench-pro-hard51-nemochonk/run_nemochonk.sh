#!/usr/bin/env bash
# Score nemochonk-nano on N random SWE-bench Pro V2 tasks with local Docker, one task at a time.
#   v2/tooling/run_nemochonk.sh [N=20] [IDS_FILE]     e.g. 51 v2/hard51_ids.txt (default: all V2 tasks)
# The task order is a fixed shuffle, so any N is a fair sample. Re-run to resume, or with a larger N to extend.
set -uo pipefail
cd "$(dirname "$0")/../.."
N=${1:-20}
IDS=${2:-}
[ -z "$IDS" ] || [ -r "$IDS" ] || { echo "cannot read $IDS (path is relative to the repo root)"; exit 1; }
OUT=jobs/nemochonk
API=http://model-server:8730/v1
export PYTHONPATH=v2/tooling
mkdir -p "$OUT"

harbor_run() { harbor run -e docker -n 1 -q -y -o "$OUT" "$@" </dev/null; }

mapfile -t ids < <(python3 -c '
import os, random, sys
ids = sorted(open(sys.argv[2]).read().split() if sys.argv[2] else os.listdir("v2/tasks")); random.Random(0).shuffle(ids)
print("\n".join(ids[:int(sys.argv[1])]))' "$N" "$IDS")
[ "${#ids[@]}" -gt 0 ] || { echo "no tasks selected"; exit 1; }

for id in "${ids[@]}"; do
  compgen -G "$OUT/$id-regrade/instance_*/verifier/reward.txt" >/dev/null && continue
  curl -sf -m 20 "$API/models" >/dev/null || { echo "model endpoint $API is down, stopping"; break; }
  [ "$(df --output=avail -BG / | tail -1 | tr -dc 0-9)" -ge 25 ] || { echo "under 25 GB free, stopping"; break; }

  image=$(sed -n 's/^docker_image = "\(.*\)"/\1/p' "v2/tasks/$id/task.toml")
  pulled=
  if ! docker image inspect "$image" >/dev/null 2>&1; then
    docker pull -q "$image" || { echo "PULL FAILED $id"; continue; }
    pulled=1
  fi

  # leftovers of an unfinished attempt; finished tasks were skipped above
  rm -rf "${OUT:?}/$id" "${OUT:?}/$id-regrade"
  echo "== $(date +%H:%M) $id"
  harbor_run -p "v2/tasks/$id" --job-name "$id" --agent-timeout-multiplier 1.3 \
    -a host_mini_swe:HostMiniSweAgent -m openai/nemochonk-nano-95b-heretic \
    --ak config_file="$PWD/v2/tooling/configs/nemochonk.yaml"
  if compgen -G "$OUT/$id/instance_*/agent/model.patch" >/dev/null; then
    harbor_run -p "v2/tasks/$id" --job-name "$id-regrade" \
      -a patch_replay:PatchReplayAgent -m replay --ak source_job="$OUT/$id"
  else
    echo "NO PATCH FILE $id (not scored, retried on the next run)"
  fi
  # only remove images this script pulled
  [ -z "$pulled" ] || docker rmi "$image" >/dev/null
done

python3 - "$OUT" "${ids[@]}" <<'P'
import glob, sys
out, ids = sys.argv[1], sys.argv[2:]
score = {}
for i in ids:
    for f in glob.glob(f"{out}/{i}-regrade/instance_*/verifier/reward.txt"):
        score[i] = float(open(f).read())
for i, s in score.items(): print("PASS" if s == 1 else "fail", i)
n, k = len(score), sum(s == 1 for s in score.values())
if n: print(f"resolved {k}/{n} = {100*k/n:.1f}% (re-graded), {len(ids)-n} of {len(ids)} not scored")
P
