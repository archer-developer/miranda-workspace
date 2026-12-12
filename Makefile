# Miranda workspace — fleet operations over the sibling service repos.
# Service repos are independent clones (repos.txt); this repo tracks only the
# control plane: standards, version policy, shared configs, go.work.

REPOS := awk '$$1!~/^\#/ && NF{print $$1}' repos.txt

.PHONY: help clone-all pull-all status-all sync audit check-all bump bump-go

help:
	@echo "clone-all   clone every repo from repos.txt (first-time setup)"
	@echo "pull-all    git pull --ff-only in every repo"
	@echo "status-all  git status -sb in every repo"
	@echo "sync        copy canonical STANDARDS.md + .golangci.yml into repos"
	@echo "audit       report version/config drift vs policy (read-only)"
	@echo "check-all   run each repo's quality gate with GOWORK=off"
	@echo "bump        make bump DEP=<module> VER=<version>"
	@echo "bump-go     make bump-go GO=<directive> TOOLCHAIN=<toolchain>"

clone-all:
	./scripts/clone-all.sh

pull-all:
	@$(REPOS) | while read -r r; do \
		echo "== $$r"; git -C $$r pull --ff-only || exit 1; \
	done

status-all:
	@$(REPOS) | while read -r r; do \
		echo "== $$r"; git -C $$r status -sb; \
	done

sync:
	./scripts/sync.sh

audit:
	./scripts/audit.sh

check-all:
	@$(REPOS) | while read -r r; do \
		[ -f $$r/go.mod ] || continue; \
		echo "== $$r"; \
		if [ -f $$r/Makefile ]; then \
			(cd $$r && GOWORK=off $(MAKE) check) || exit 1; \
		else \
			(cd $$r && GOWORK=off go build ./... && GOWORK=off go vet ./... && GOWORK=off go test ./...) || exit 1; \
		fi; \
	done

bump:
	@test -n "$(DEP)" && test -n "$(VER)" || { echo "usage: make bump DEP=<module> VER=<version>"; exit 2; }
	./scripts/bump.sh "$(DEP)" "$(VER)"

bump-go:
	@test -n "$(GO)" && test -n "$(TOOLCHAIN)" || { echo "usage: make bump-go GO=1.26.0 TOOLCHAIN=go1.27.5"; exit 2; }
	./scripts/bump-go.sh "$(GO)" "$(TOOLCHAIN)"