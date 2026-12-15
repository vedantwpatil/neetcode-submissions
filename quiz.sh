#!/usr/bin/env bash
# Pick 3-4 solved problems to redo on neetcode.io (half first solved in the last 14 days, half older).
# Usage: ./quiz.sh [count]   (count must be 2-5; default 3-4)
set -euo pipefail

cd "$(dirname "$0")"

n=${1:-$((RANDOM % 2 + 3))}
[[ $n =~ ^[2-5]$ ]] || {
  echo "count must be 2-5" >&2
  exit 1
}

older_git=''
if git rev-parse --verify HEAD >/dev/null 2>&1; then
  older_git=$(git -c core.quotePath=false log --before="14 days ago" --diff-filter=A \
    --name-only --format= -- ':(glob)*/*/submission-*' |
    awk -F/ 'NF==3 {print $1 "/" $2}' | sort -u)
fi

recent=()
older=()
while IFS= read -r dir; do
  if [[ $'\n'$older_git$'\n' == *$'\n'"$dir"$'\n'* ]]; then
    older+=("$dir")
  else
    recent+=("$dir")
  fi
done < <(find . -mindepth 3 -maxdepth 3 -type f -name 'submission-*' -not -path './.git*' |
  awk -F/ '{print $2 "/" $3}' | sort -u)

r=${#recent[@]}
o=${#older[@]}
(( r + o > 0 )) || {
  echo "no solved problems found" >&2
  exit 1
}

want_recent=$((n / 2))
take_recent=$(( r < want_recent ? r : want_recent ))
need_older=$(( n - take_recent ))
take_older=$(( o < need_older ? o : need_older ))
need_recent=$(( n - take_older ))
take_recent=$(( r < need_recent ? r : need_recent ))

pick() {
  local want=$1
  shift
  local shuffled=() line
  while IFS= read -r line; do
    shuffled+=("$line")
  done < <(printf '%s\n' "$@" | sort -R)
  printf '%s\n' "${shuffled[@]:0:want}"
}

i=1
print_picks() {
  local tag=$1
  shift
  local dir slug topic
  while IFS= read -r dir; do
    slug=$(basename "$dir")
    topic=$(basename "$(dirname "$dir")")
    printf '%d. %s  [%s · %s]\n   https://neetcode.io/problems/%s/question\n' \
      "$i" "$slug" "$topic" "$tag" "$slug"
    i=$((i + 1))
  done < <(pick "$@")
}

if (( take_recent > 0 )); then
  print_picks recent "$take_recent" "${recent[@]}"
fi
if (( take_older > 0 )); then
  print_picks older "$take_older" "${older[@]}"
fi
