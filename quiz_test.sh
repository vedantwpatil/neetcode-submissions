#!/usr/bin/env bash
# Offline check for quiz.sh. Usage: ./quiz_test.sh
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT

# commit <repo> <date> <topic> <problem> <file>
commit_sub() {
  local repo=$1 date=$2 topic=$3 slug=$4 file=$5
  mkdir -p "$repo/$topic/$slug"
  printf 'pass\n' >"$repo/$topic/$slug/$file"
  git -C "$repo" add -A
  GIT_AUTHOR_DATE="$date" GIT_COMMITTER_DATE="$date" \
    git -C "$repo" -c user.name=t -c user.email=t@t -c commit.gpgsign=false \
    commit -qm "$slug $file"
}

init_repo() {
  local repo=$1
  rm -rf "$repo"
  mkdir -p "$repo"
  git init -q "$repo"
  cp "$here/quiz.sh" "$repo/quiz.sh"
  chmod +x "$repo/quiz.sh"
}

# assert_counts <output> <expected_recent> <expected_older> <expected_total>
assert_counts() {
  local out=$1 exp_r=$2 exp_o=$3 exp_total=$4
  local got_r got_o got_total distinct
  got_r=$(printf '%s\n' "$out" | grep -c ' · recent\]$' || true)
  got_o=$(printf '%s\n' "$out" | grep -c ' · older\]$' || true)
  got_total=$(printf '%s\n' "$out" | grep -c '^[0-9][0-9]*\. ' || true)
  distinct=$(printf '%s\n' "$out" | awk '/^[0-9]+\. / {print $2}' | sort -u | wc -l | tr -d ' ')
  [[ $got_r -eq $exp_r && $got_o -eq $exp_o && $got_total -eq $exp_total && $distinct -eq $exp_total ]] || {
    echo "assertion failed: got recent=$got_r older=$got_o total=$got_total distinct=$distinct (expected $exp_r/$exp_o/$exp_total)" >&2
    printf '%s\n' "$out" >&2
    exit 1
  }
}

now=$(date -u +%Y-%m-%dT%H:%M:%SZ)
old="2020-01-01T12:00:00Z"
topic="Data Structures & Algorithms"

# 1. Normal split (3 recent + 4 older), topic with spaces and '&'
init_repo "$t/r1"
for p in r-one r-two r-three; do commit_sub "$t/r1" "$now" "$topic" "$p" submission-0.py; done
for p in o-one o-two o-three o-four; do commit_sub "$t/r1" "$old" "$topic" "$p" submission-0.py; done
# non-problem directory under docs/ must be ignored
mkdir -p "$t/r1/docs/sub"

assert_counts "$("$t/r1/quiz.sh" 4)" 2 2 4
assert_counts "$("$t/r1/quiz.sh" 3)" 1 2 3

out_def=$("$t/r1/quiz.sh")
def_total=$(printf '%s\n' "$out_def" | grep -c '^[0-9][0-9]*\. ' || true)
[[ $def_total -eq 3 || $def_total -eq 4 ]] || {
  echo "default count must be 3 or 4, got $def_total" >&2
  exit 1
}

# 2. Redo of an older problem must not promote it to recent; deleted problem never picked
init_repo "$t/r2"
commit_sub "$t/r2" "$now" "$topic" true-recent submission-0.py
for p in old-a old-b old-c; do commit_sub "$t/r2" "$old" "$topic" "$p" submission-0.py; done
commit_sub "$t/r2" "$now" "$topic" old-a submission-1.py
commit_sub "$t/r2" "$old" "$topic" deleted-prob submission-0.py
git -C "$t/r2" rm -qr "$topic/deleted-prob"
git -C "$t/r2" -c user.name=t -c user.email=t@t -c commit.gpgsign=false commit -qm "rm deleted-prob"

out_r2=$("$t/r2/quiz.sh" 4)
assert_counts "$out_r2" 1 3 4
if printf '%s\n' "$out_r2" | grep -q 'deleted-prob'; then
  echo "deleted problem should never be picked" >&2
  exit 1
fi

# 3. Long break (0 recent, 5 older) -> backfills all 4 from older
init_repo "$t/r3"
for p in o1 o2 o3 o4 o5; do commit_sub "$t/r3" "$old" "$topic" "$p" submission-0.py; done
assert_counts "$("$t/r3/quiz.sh" 4)" 0 4 4

# 4. Brand new repo (5 recent, 0 older) -> backfills all 4 from recent
init_repo "$t/r4"
for p in r1 r2 r3 r4 r5; do commit_sub "$t/r4" "$now" "$topic" "$p" submission-0.py; done
assert_counts "$("$t/r4/quiz.sh" 4)" 4 0 4

# 5. Validation errors & empty repo
if "$t/r1/quiz.sh" 1 2>/dev/null || "$t/r1/quiz.sh" 6 2>/dev/null; then
  echo "expected failure for out-of-range count" >&2
  exit 1
fi
init_repo "$t/empty"
if "$t/empty/quiz.sh" 2>/dev/null; then
  echo "expected failure for empty repo" >&2
  exit 1
fi

echo ok
