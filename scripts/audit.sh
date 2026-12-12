#!/usr/bin/env bash
# Read-only drift report: every repo's go.mod and synced configs vs the
# workspace policy (versions.txt, canonical .golangci.yml, STANDARDS.md).
# Exits 1 when drift is found. Known backlog: STANDARDS.md "Cleanup backlog".
set -u
cd "$(dirname "$0")/.."
drift=0

policy_go=$(awk '$1=="go"{print $2}' versions.txt)
policy_toolchain=$(awk '$1=="toolchain"{print $2}' versions.txt)
# Documented lint-config deviations — see STANDARDS.md, Exceptions.
lint_exceptions="miranda miranda-auth miranda-llm"

while read -r name _url; do
	case "$name" in ''|'#'*) continue ;; esac
	[ -f "$name/go.mod" ] || continue

	got_go=$(awk '$1=="go"{print $2}' "$name/go.mod")
	if [ "$got_go" != "$policy_go" ]; then
		echo "DRIFT $name: go $got_go (policy $policy_go)"; drift=1
	fi
	got_tc=$(awk '$1=="toolchain"{print $2}' "$name/go.mod")
	if [ "$got_tc" != "$policy_toolchain" ]; then
		echo "DRIFT $name: toolchain '${got_tc:-none}' (policy $policy_toolchain)"; drift=1
	fi

	while read -r mod ver; do
		case "$mod" in ''|'#'*|go|toolchain) continue ;; esac
		# Direct requires only: in go.mod, indirect lines end with "// indirect".
		got=$(awk -v m="$mod" '$1==m && $4!="indirect"{print $2}' "$name/go.mod")
		[ -n "$got" ] || continue
		if [ "$got" != "$ver" ]; then
			echo "DRIFT $name: $mod $got (policy $ver)"; drift=1
		fi
	done < versions.txt

	case " $lint_exceptions " in
		*" $name "*) ;;
		*)
			if [ ! -f "$name/.golangci.yml" ]; then
				echo "DRIFT $name: .golangci.yml missing (run make sync)"; drift=1
			elif ! cmp -s .golangci.yml "$name/.golangci.yml"; then
				echo "DRIFT $name: .golangci.yml differs from canonical (run make sync)"; drift=1
			fi
			;;
	esac

	if [ -f "$name/STANDARDS.md" ] && ! cmp -s STANDARDS.md "$name/STANDARDS.md"; then
		echo "DRIFT $name: STANDARDS.md copy differs from canonical (run make sync)"; drift=1
	fi
done < repos.txt

if [ "$drift" -eq 0 ]; then
	echo "audit: no drift"
else
	echo "audit: drift found (see above)"
fi
exit "$drift"