#!/usr/bin/env bash
# Copy canonical shared files into service repos; commit the copies there.
# Repos with documented lint-config deviations (STANDARDS.md, Exceptions)
# keep their own .golangci.yml and only receive STANDARDS.md.
set -eu
cd "$(dirname "$0")/.."
lint_exceptions="miranda miranda-auth miranda-llm"
while read -r name _url; do
	case "$name" in ''|'#'*) continue ;; esac
	if [ ! -f "$name/go.mod" ]; then
		echo "skip  $name (no go.mod)"
		continue
	fi
	cp STANDARDS.md "$name/STANDARDS.md"
	case " $lint_exceptions " in
		*" $name "*) echo "sync  $name: STANDARDS.md (lint config is a documented exception)" ;;
		*)
			cp .golangci.yml "$name/.golangci.yml"
			echo "sync  $name: STANDARDS.md .golangci.yml"
			;;
	esac
done < repos.txt
echo "Done. Review and commit the copies inside each service repo."