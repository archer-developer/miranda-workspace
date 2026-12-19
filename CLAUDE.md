# Miranda workspace — routing rules for AI agents

This directory is the **workspace / control plane** of the Miranda personal
assistant: 13 sibling repos, one system. This git repo tracks only umbrella
files (standards, version policy, shared configs, the shared `design-system/`,
`go.work`); every `miranda-*/` directory is an independent clone, gitignored
here. Qwen Code reads this file via `context.fileName` in
`.qwen/settings.json`; Claude Code reads it natively.

## Context discipline (hard rules)

- Load only what the task needs. Pick the target repo(s) from the index
  below, then read **that repo's own `CLAUDE.md`** — it is the source of
  truth for the service. Never read all repos' docs "to be safe".
- Cross-repo surveys (inventories, version drift, "how does X flow through
  the system") go to an Explore subagent returning a compact summary, not
  into the main context.
- This file stays a router (~100 lines max). Service details live in the
  service's `CLAUDE.md`; family-wide rules live in `STANDARDS.md`.
- `STANDARDS.md` is binding for every service (canonical copy here, synced
  copies in the repos). `miranda-service-skeleton` is the executable
  template for new services.
- `design-system/` is the canonical design language for every Miranda UI
  (tokens, components, copy rules). Changes land here first; services
  consume it, never fork it.
- Documentation conventions (ADR format, executed-plan archives) are in
  `STANDARDS.md`; each service keeps its own `docs/adr/` and
  `docs/plans/archive/`.

## Repo index

| Repo | Role |
|---|---|
| `miranda` | Core orchestrator ("brain"): agent loop, sessions, memory, keyring, web UI, Telegram, HA Assist; MCP client of the services below |
| `miranda-auth` | Credential/key authority: passwords, WebAuthn passkeys, keyring, sessions; HTTPS + per-client bearer (not MCP) |
| `miranda-llm` | Shared Go **library**: LLM providers, router/fallback, key rotation, traces, embeddings; consumed as a versioned module |
| `miranda-diary` | Diary/notes MCP server; SQLite + Gemini embeddings; per-user encryption, TLS by default |
| `miranda-medical-card` | Medical-record MCP server; `medical.ask` agent loop, document OCR/extraction pipeline |
| `miranda-medical-profile` | Personal medical-profile PWA (profile + documents): Go BFF, verify-only miranda-auth client, MCP client of medical-card (`profile`/`list_documents`/`download_file`); sibling of baby-terminal for the user's own card; no LLM, no storage |
| `miranda-yazio` | YAZIO food-diary MCP server (unofficial REST API); closed multi-tenant |
| `miranda-code-execution-sandbox` | MCP server running untrusted bash/python in hardened Docker containers (the family's only Docker exception) |
| `miranda-tts` | TTS: Wyoming TCP :10400 for HA + MCP HTTP :8794 (`speak`/`stop`) for miranda |
| `miranda-stt` | Wyoming TCP :10300 STT for HA; streams PCM to Gemini Live |
| `miranda-baby-terminal` | Child terminal: Go BFF + installable PWA (in development); verify-only miranda-auth client, MCP client of medical-card; no LLM, no storage |
| `miranda-wakeword` | **Python** training pipeline for the Russian wake word "Миранда" (ESP32/ESPHome); not Go |
| `miranda-service-skeleton` | Template for new MCP services; its CLAUDE.md documents the family conventions in depth |

Routing hints: auth/passkeys/keyring → `miranda-auth` (+ `miranda` for
keyring consumers). LLM providers/routing/embeddings → `miranda-llm` and its
consumers (`miranda`, `miranda-medical-card`, `miranda-tts`). Voice pipeline
→ `miranda-stt` / `miranda-tts` / `miranda-wakeword`. New service → bootstrap
from `miranda-service-skeleton`.

## Workspace operations

- `make clone-all` — first-time setup: clone every repo from `repos.txt`.
- `make audit` — read-only drift report: go.mod versions and synced configs
  vs `versions.txt` / canonical `.golangci.yml`.
- `make sync` — copy canonical `STANDARDS.md` + `.golangci.yml` into the
  repos (documented lint exceptions are skipped); commit the copies there.
- `make bump DEP=<module> VER=<version>` — bump one dependency in every repo
  that requires it directly (runs with `GOWORK=off`).
- `make bump-go GO=<directive> TOOLCHAIN=<toolchain>` — align `go`/`toolchain`
  in every go.mod **and** the root `go.work`, and update `versions.txt`.
- `make check-all` — fleet quality gate with `GOWORK=off` (published module
  versions, not local checkouts). `make pull-all` / `make status-all` —
  fleet git operations.

## go.work rules

- The root `go.work` (committed **here**, in the workspace repo) is the only
  workspace file; service repos never commit `go.work` or `replace`
  directives. Local dev resolves `miranda-llm` from the sibling checkout.
- Any Go version change goes through `make bump-go`, which updates the
  `go.work` directive together with every go.mod (go.work's `go` must be ≥
  every module's).
- `go.work` masks published-version drift — that is why `make audit` and
  `make check-all` exist and run against the real go.mod files / `GOWORK=off`.
- `GOPRIVATE=github.com/archer-developer/*` is required for module fetches.

## Changing standards or versions

Edit `STANDARDS.md` / `versions.txt` here → `make sync` / `make bump` →
`make check-all` → commit in each affected repo. Never edit a synced
`STANDARDS.md` copy inside a service repo; `make audit` will flag it.
Deploying (`make deploy` in a service repo) stays a deliberate, confirmed
action — it is not auto-approved.