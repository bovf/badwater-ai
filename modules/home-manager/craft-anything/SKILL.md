---
name: craft-anything
disable-model-invocation: true
description: Use Craft Anything's managed GUI/CLI/MCP for explicitly authorized software investigations and projects. Start read-first in Clean room; never run setup, capture, providers or rebuilds merely to inspect capabilities.
---

# Craft Anything — permission first

The `artcraft-nix` producer owns the source-built `craft-anything` GUI and
`craft-anything-cli`. Use the installed versions, not AppImage self-updaters,
`cargo install`, runtime browser installers or another daemon. This skill does
not start the app/server and does not replace the existing REA integration.

## Start safely

1. Establish the exact authorized target/project, intended operation and permitted
   output. Installation/connection does not authorize reading a target, capturing
   a screen, running code, using an account/provider or rebuilding software.
2. Pi's builtin `/mcp` is the sole config/auth owner. This server is declared
   **disabled by default**; a human explicitly connects it. Managed Nix switches
   restore the declared state. Persist project overrides only with permission.
3. The managed command forces `--clean-room mcp`, without `--allow-run`, `--deep`,
   `--all-tools`, `--inbox` or an implicit project. Only eight exact read tools are
   exposed through codemode; other/unknown tools remain hidden even if they claim
   read-only hints. Begin with `list_toolsets` or `core_session_show`.
4. Existing evidence/journals may contain source, screenshots or private data.
   Obtain permission before reading/sharing them with Pi's model; use compact
   summaries and explicitly selected records, not bulk exports.

## Escalation is separate

Named target opening, additional toolsets, Deep mode, filesystem writes, captures,
network access, account/key use, command execution and agent-driven rebuilds each
need explicit scope/permission. Request narrowly scoped tool-policy changes; do
not silently expose every tool, reinterpret a failed check as approval or use an
ambient CLI fallback to bypass Pi's exposure policy.

Clean room is an application policy, **not an OS sandbox**. A connected server
runs as the user, loads Craft Anything's settings/configured plugins and writes
its own runtime logs. Do not treat skill text/tool allowlists as filesystem or
network isolation. Use private synthetic fixtures for tests; never use a personal
browser profile, home/document tree, media, secrets or login merely for a smoke test.

Do not run `craft-anything-cli setup` or `uninstall`: they write/remove other
agent clients' registrations/skills and conflict with managed ownership.
`doctor` can probe configured AI backends; ask before it contacts accounts/services.
GUI agent builders use their own separate sign-in and can spend quota or execute
project dependencies. Never start one just to validate package installation.

[Upstream v0.3.0 guide](https://github.com/storytold/craft-anything/blob/v0.3.0/README.md)
· [tool coverage](https://github.com/storytold/craft-anything/blob/v0.3.0/docs/tool-status.md)
· [agent boundaries](https://github.com/storytold/craft-anything/blob/v0.3.0/docs/claude-code.md).
