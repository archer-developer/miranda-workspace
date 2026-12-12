#!/usr/bin/env bash
# Clone every repo from repos.txt into ./<name> (first-time workspace setup).
set -eu
cd "$(dirname "$0")/.."
while read -r name url; do
	case "$name" in ''|'#'*) continue ;; esac
	if [ -d "$name" ]; then
		echo "exists $name"
	else
		git clone "$url" "$name"
	fi
done < repos.txt