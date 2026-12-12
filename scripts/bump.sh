#!/usr/bin/env bash
# Bump one dependency in every repo that requires it directly.
# Usage: ./scripts/bump.sh <module> <version>   (make bump DEP=... VER=...)
# Runs with GOWORK=off so resolution uses published versions, not go.work.
set -eu
cd "$(dirname "$0")/.."
[ $# -eq 2 ] || { echo "usage: bump.sh <module> <version>" >&2; exit 2; }
mod=$1 ver=$2

if [ "$mod" = "github.com/archer-developer/miranda-llm" ]; then
	echo "note: tag miranda-llm first (git -C miranda-llm tag $ver && git -C miranda-llm push origin $ver);"
	echo "      consumers pin tags, not pseudo-versions (STANDARDS.md)."
fi

touched=0
while read -r name _url; do
	case "$name" in ''|'#'*) continue ;; esac
	[ -f "$name/go.mod" ] || continue
	awk -v m="$mod" '$1==m && $4!="indirect"{f=1} END{exit !f}' "$name/go.mod" || continue
	echo "== $name: go get $mod@$ver"
	(cd "$name" && GOWORK=off go get "$mod@$ver" && GOWORK=off go mod tidy)
	touched=$((touched + 1))
done < repos.txt
echo "Bumped $touched repo(s). Now: make check-all, then commit each repo."