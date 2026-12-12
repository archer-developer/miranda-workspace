#!/usr/bin/env bash
# Align the Go toolchain across the family: every go.mod AND the root go.work
# (go.work's go directive must be >= every module's), plus versions.txt.
# Usage: ./scripts/bump-go.sh <go-directive> <toolchain>   e.g. 1.26.0 go1.27.5
set -eu
cd "$(dirname "$0")/.."
[ $# -eq 2 ] || { echo "usage: bump-go.sh <go-directive> <toolchain>" >&2; exit 2; }
go_ver=$1 toolchain=$2

while read -r name _url; do
	case "$name" in ''|'#'*) continue ;; esac
	[ -f "$name/go.mod" ] || continue
	echo "== $name: go mod edit -go=$go_ver -toolchain=$toolchain"
	(cd "$name" && GOWORK=off go mod edit -go="$go_ver" -toolchain="$toolchain")
done < repos.txt

go work edit -go="$go_ver" -toolchain="$toolchain"
sed -i.bak -e "s/^go .*/go $go_ver/" -e "s/^toolchain .*/toolchain $toolchain/" versions.txt
rm versions.txt.bak
echo "Updated every go.mod, root go.work, versions.txt. Now: make check-all, then commit each repo."