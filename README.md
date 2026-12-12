# badwater-ai

Home Manager module for Badwater AI agent integrations.

This flake owns integration policy only. It does **not** package Pi or graphify.
Consumers provide packages through nixpkgs overlays, usually from:

```text
pi-nix       -> pi-coding-agent, pi-vim, pi-search, Pi packages, optional REA
graphify-nix -> graphifyy + local .nix extractor
```

`pi-nix` consumes the official Pi 1.8.0 stable-release recipe with the consumer's
followed nixpkgs and retains supported schema/Durable/Chord artifacts in the same host.
Upstream removed experimental server/client/protocol packages; with approval,
supported native SDK/child lifecycle and bundled CLI RPC replace the retired
Unix-handshake contract. This module still owns policy, not a core build.
The integration test uses that core's Node 22 and hoisted coding-agent root
(`lib/pi/node_modules/@earendil-works/pi-coding-agent`).

## Remote

```text
git@gitlab.dobryops.com:nix/badwater-ai.git
```

## Outputs

```nix
homeManagerModules.default
homeManagerModules.ai

apps.${system}.fmt
apps.${system}.update
devShells.${system}.default
```

## Consumer example

The tested AI tooling and complete Craft policy updates are promoted to canonical
`main` with operator approval. Normal main-push CI synchronizes the source-only
GitHub/Codeberg mirrors. Feature branches remain historical; no provider, target,
activation or workflow-resume authority is implied by publication.

```nix
inputs.badwater-ai = {
  url = "github:bovf/badwater-ai";
  inputs.nixpkgs.follows = "nixpkgs";
};

# In Home Manager modules:
inputs.badwater-ai.homeManagerModules.default
```

## Pi integration

```nix
badwater.ai.pi = {
  enable = true;
  vim.modal.enable = false;
  webSearch.enable = true;
  settings.commitRules = true;

  packages = with pkgs.piPackages; [
    hunk-review
    pi-open-tui
    pi-subagents
    remote-pi
    ponytail
    pi-wait-what
    pi-lsp
    pi-chrome-devtools
    pi-btw
    pi-goal
  ];
};
```

OpenCode 2 terminal themes use `programs.opencode.cli.theme.name`; OpenCode 1 retains `tui.theme`. Provider and Graphify settings stay in `opencode.json`. This does not change `mutableSettings` or overwrite an existing user-owned CLI file.

Pi packages are exposed to Pi through stable Home Manager symlinks:

```text
~/.pi/agent/nix-packages/<name>
```

The generated Pi settings use those stable paths, not raw `/nix/store/...` paths
and not runtime `npm:` installs.

`settings.commitRules = true` installs a Pi `before_agent_start` extension that
appends concise-commit/no-trailer instructions to the system prompt. It is agent
guidance, not a Git hook enforcing commit contents.

Settings and keybindings are writable copies re-applied on each Home Manager
switch; runtime edits can be overwritten. The external-editor binding remains
`ctrl+e`; enabling pi-vim reserves Escape for normal mode and uses `ctrl+c` to
interrupt. Pi `1.5.0`'s CLI loads `~/.pi/agent/mcp.json` through its built-in
MCP extension; SDK sessions must explicitly load the built-in extensions.
When the stable `pi-archimedes` package is selected, generated settings force
`"archimedes.mcp": { "enabled": false }`, preserving other keys in that
namespace. Pi's built-in MCP owns `/mcp` and the server connections; all other
Archimedes components and packaged image/delegation exclusions are unchanged.
This avoids older Archimedes' lazy `/mcp` registration bypassing Pi's load-time
replacement check. Archimedes `2.9` removes its MCP component; the setting remains
as a compatibility guard for older packages. Do not re-enable that component
alongside the builtin.
Web search also has a CLI and skill fallback; default MCP exposure uses codemode.

Selecting `pi-chrome-devtools` supplies `defaultTools = ["+codemode"]` before
merging `extraSettings`. Chrome 0.54 no longer activates host tools itself, and
MCP connects in the background: browser capabilities must not depend on its
connection timing. The additive default preserves Pi's normal tools; an explicit
`extraSettings.defaultTools` still wins. Users intentionally disabling codemode
should select Chrome's direct/lazy exposure. No browser is launched at startup.

## Official Antigravity CLI (default off)

`badwater.ai.agyCli.enable` adds the caller's pinned nixpkgs `antigravity-cli`
(`agy`), with self-updates disabled and the unfree output marked local-only.
Use `agy` directly from the terminal. The option installs no Pi package,
provider, or account bridge, and starts no process. Keep the CLI out of shared
cache publication. Google sign-in and model choices in AGY remain manual.

## KiCad workflow (default off)

[KiCad workflow options](docs/kicad-workflow.md) independently select a local CLI, Pi/OpenCode skills, and an optional project-scoped read-only stdio connection. The consumer supplies the workflow overlay and selects the host; no KiCad input, credentials, or new MCP writer belongs in this flake.

## Screenshot evidence (default off)

`badwater.ai.pi.screenshot.enable` selects the Linux skill/CLI and passive stdio
MCP through the sole existing owner. Captures, GUI focus/clipboard changes,
model-image sharing and publication need distinct approved scope. No WM settings
or credentials change. [Policy and backend contract](docs/screenshot.md).

## GitLab client (default off)

`badwater.ai.pi.gitlab` selects the managed skill/CLI and registers a disabled
native HTTPS MCP entry with exact read-tool overrides. Explicit host and human
authorization are required; no credentials, global GLab configuration or second
MCP owner are written. [Options, permissions and validation](docs/gitlab.md).

### Per-home RPIV selections

`badwater.ai.pi.rpiv.todo.enable` adds the standalone Todo package. Independent default-off switches exist for `rpiv.ask-user-question.enable`, `rpiv.btw.enable`, `rpiv.skills.changelog.enable`, and `rpiv.skills.create-handoff.enable`. Selecting RPIV BTW and `pi-btw` together is an error. Disabled components do not force a package or write configuration. Voice and the workflow/telemetry suite are not part of this module.

## Retired integrations

Senior Swarm is retired. The module no longer installs its controller, browser or Context7 entry. Normal `pi-subagents` and the separate screenshot integration are unchanged. No activation removes private swarm state.

## UX/UI skills (default off)

`badwater.ai.pi.uxUiSkills.enable = true` adds one stable producer skill package
and its scoped QA runner on Linux, requiring Pi. It exposes 23 `ux-ui-` skills,
preserves nine user-only flags and omits the three Claude-only workflows. No
hooks/global instructions/agent profiles/MCP/server or new writer are installed;
existing preferences and package order remain. Disabled/other-host selections
stay lazy. The consumer opts in only Heavy/Spy.
[Commands, boundaries and policy checks](docs/ux-ui-skills.md).

## Pi category options

`badwater.ai.pi.categories` organizes Pi extensions, skills, and helpers into
six active subcategories (`ui`, `dev`, `session`, `workflow`, `frontend`,
`creative`) plus an explicit `unused` category. For every active subcategory,
`<category>.all = true` enables 100% of its items via `lib.mkDefault true`, so
any `<category>.<item>.enable = false` overrides it cleanly without
`lib.mkForce` (and `<item>.package` overrides a package such as WSL's
`remote-pi` proxy). Startup MCPs (`dev.graphify.mcp`, `dev.webSearch.mcp`)
remain explicit boolean flags. Items in `categories.unused` stay packaged and
tested but are never imported unless explicitly enabled with
`categories.unused.<name>.enable = true`. Active host and domain integrations
(`gitlab`, `rea`, `artcraft.mcp`, `kicadWorkflow`) remain explicit top-level
options.

## Pi default model

Set `badwater.ai.pi.defaultProvider` and `defaultModel` as a pair when opting
a home into a specific model. Both are unset by default. For Gemini 4 Neon the
pair is `"google"` and `"gemini-4-neon"`, as listed in Pi 1.9.1's catalog.
This uses the built-in Gemini API provider with existing authentication, not
Antigravity or its standalone CLI. Do not put credentials in the flake.

## OpenAI subscription maximum context

```nix
badwater.ai.pi = {
  enable = true;
  openai.maxContext = true; # default false
  defaultProvider = "openai"; # existing ChatGPT sign-in; no auth migration
  defaultModel = "gpt-6.1-sol";
};
```

This consumes `pi-nix`'s `pi-coding-agent.openaiCodexContextWindows` metadata:
the eleven reviewed high-context metadata entries retain 1,050,000 context tokens
under `openai` and legacy `openai-codex`; retired Spark keeps its 128k declaration.
The stable Pi1.5 subscription catalog no longer lists Spark or GPT-5.5: unchanged
metadata does not resurrect missing/retired models or change catalog availability.
Newly packaged GPT6.1 Terra retains its release-owned API272k/Codex500k limits
and ordinary compaction, outside the override map. GPT6.2 Astra and Sol now join
the reviewed map at 1,050,000 after official model-card/Codex-source review; their
272k/500k catalog defaults are not maximums. Older release catalogs do not acquire
invented models: overrides apply when Pi discovers those IDs through its normal
newer cached catalog. Other
provider/model metadata, classifier models and authentication remain unchanged.
An older/custom Pi package without the metadata fails the module assertion.

Activation after `writeBoundary` uses dry-run-aware `run` to merge only the
owned `contextWindow` fields into regular writable `~/.pi/agent/models.json`.
New files are private 0600; unrelated providers, model fields and credential
values remain opaque/preserved and never enter the ownership manifest.
Disablement restores the original owned context fields; it does not delete
sessions or application data. Invalid JSON/schema, symlinks and hardlinks fail
closed without replacing the files (JSON-with-comments must be repaired
explicitly). Nothing reads or changes `auth.json`.

Per-model compaction reserves 150,000 tokens for the eleven 1.05M models, so the
threshold is approximately 900,000; ordinary `keepRecentTokens`, compaction
settings and other models retain their previous behavior. Explicit per-model
`extraSettings.compaction.modelOverrides` take precedence. The option does not
force model choices in agents/schedules; native Pi sessions/children load shared
settings, while custom SDK runtimes and other CLI clients need their own policy.
Restart existing Pi/child runners after activation; old summaries cannot be
expanded back into original history. No automatic activation is provided.

Limits are [reviewed in pi-nix](https://github.com/bovf/pi-nix/blob/main/docs/openai-context.md),
not guessed for future models. Spark is retired; GPT-5.5 has announced October 14,
2026 subscription retirement. This sets client metadata, not server entitlement,
quota or media-sharing consent. A live long-context request remains a separately
approved, allowance-consuming check. Test preservation/restore offline with
`nix build .#checks.x86_64-linux.pi-openai-context --no-link`.

## REA integration (default off)

```nix
badwater.ai = {
  rea.enable = true; # CLI, supplied by pi-nix's overlays.default or overlays.rea
  pi = {
    enable = true;
    rea.enable = true; # packaged reverse-engineer-anything skill
    rea.mcp.enable = true; # stdio via the existing builtin MCP owner
    # rea.mcp.exposure = "codemode"; # default; deferred/direct/hidden also supported
  };
};
```

All three enables default to false; this reusable policy selects no users or
hosts. Consumer configuration owns Heavy/Spy-only opt-ins. CLI-only installation
is supported without Pi; either Pi integration requires both Pi and REA enabled.
Opt-in is supported only on **x86_64-linux** and otherwise fails a clear assertion.
Disabled REA does not evaluate the unsupported producer package. A package override
must retain pi-nix's reviewed `mcpArgs = ["mcp"]` and `skillRelativePath` metadata.

Nix owns the executable, runtime backends, skill and registration: the skill is
linked from `share/rea/skills/reverse-engineer-anything`, and MCP uses the immutable
store command `.../bin/rea` with packaged arguments `["mcp"]`. Never run `rea setup`,
update/uninstall, npx, global npm installation, or runtime backend acquisition.
REA adds no service, activation writer, permission/capture group, ptrace/sysctl or
udev change. Only `badwaterPiMcp`, after `writeBoundary`, reconciles its declaration
through Home Manager's dry-run-aware `run` helper. Existing opaque MCP servers and
optional metadata remain; conflicting unmanaged names fail closed. Disabling REA
removes only its owned registration, not user projects/caches/preferences/auth.
Existing regular MCP private modes are preserved, ownership manifests default to
0600, and new MCP files/store-symlink migrations retain the existing 0644 default.
Do not put credentials in Nix-store declarations. Invalid schemas/arguments,
non-store symlinks and hardlinks fail without replacing the original files.

REA 7.1.0 advertises **285 MCP tools / 6 prompts**, not 285 installed backends.
The reviewed bundle includes Ghidra 12.2/JDK25, Rizin, GNU binutils, process utilities,
native PTY support and built-in static artifact/JavaScript/Electron/.NET parsers.
Frida, Android/JADX/Apktool/adb, firmware Binwalk/Unblob, browser, capture/signal,
pwntools/pwndbg/GDB and proprietary Hopper/IDA/Kuna/JEB backends are omitted;
no credentials, proprietary licenses or backend downloads are supplied. Compact
input schemas are retained; REA 7 omits output schemas by default and offers
a separate compact output profile. Large catalogs use
Pi codemode by default; an explicit `defaultTools` excluding codemode requires a
different exposure or an explicit `+codemode` choice, never a silent override.

**Installation/discovery is not consent and REA is not a sandbox.** Before real
tool calls, obtain task-specific approval for the target and operations. Do not
execute/attach real processes, access devices/credentials, capture traffic, launch
browsers, contact providers or remote targets, relax permissions, or share local
artifact/tool output with a model without explicit authorization. Static output
can itself contain private/proprietary content. A catalog entry or an installed
capture-capable utility grants no permission to use it. Offline synthetic
initialize/list/startup checks establish neither live-target safety nor omitted
backend availability.

## Local update candidate (2026-12-09)

Owner nixpkgs advances to `81aaf405385a4a2b475fa9983647adf5e057f87b`.
The SDK and bundled CLI discovery fixtures expect Graphify 0.9.129's 13 tools
and REA 7.0.0's exact 274 source-owned catalog entries. REA adds 11 names;
discovery is not live operation or backend acceptance. No runtime policy,
permissions, settings ownership, provider defaults, or activation hooks change.

## Historical update candidate (2026-11-29)

The sole nixpkgs input advances to `9de57ddbd4f8f6001f08020a2db0187e2e499888`.
The Pi 1.7.0 fixtures check Graphify 0.9.123's 13 source-owned tools, including
`import_cycles`. Taste and Cook use the existing `badwater.ai.pi.packages`
interface; there is no new policy option, extension or MCP writer.
Only the private `chore/update-pi-tooling-2026-11-29` candidate is in scope.

## Accepted update snapshot (2026-11-25)

Refresh the sole nixpkgs input to `619c39f6eac5d1ed6b8f073a9414baf7034b2356`.
Pi 1.6.1 consumer fixtures expect the exact REA 6.10.1 catalog and 12 Graphify
0.9.120 tools, including the new read-only `affected` traversal. No policy or
default changes: the 23 UX/UI skills, max-context opt-in, sole MCP writer,
Craft Anything Clean room/eight-read allowlist and disabled connection are retained.
Originally tested privately, then promoted through normal mirror CI after acceptance.

## Graphify integration

```nix
badwater.ai.graphify = {
  enable = true;
  package = pkgs.graphify;
  extras = [ "mcp" "pdf" "svg" "openai" "terraform" ];
  openaiKey.enable = true;
};
```

Enable each host's `graphify.enable` and `graphify.mcp.enable` separately, e.g.
`badwater.ai.pi.graphify.enable = true`. The module installs the corresponding
skills and `references/` sidecars for Pi, Claude Code, and opencode, plus MCP
wiring when requested.

The skill preamble bypasses upstream imperative installation and records the
Nix `graphify-python` wrapper for subsequent Python steps. The supplied package
must support `.override { extras = ...; }`, provide `bin/graphify` and
`bin/graphify-python`, and ship `graphify/skill{,-pi,-opencode}.md` and
`graphify/skills/{claude,pi,opencode}/references/` under the consumer's
`pkgs.python3.sitePackages`. The MCP wrapper calls `python -m graphify.serve`
with a graph path and uses the default stdio transport.

`openaiKey.enable` requires the consumer's sops module and secret declaration.
It reads the key only when the zsh `graphify` function runs, passing it to that
command rather than exporting it globally (which could change Pi OAuth billing).
This does not inject the key into MCP or direct `graphify-python` invocations.

## Apps / development

```bash
export NIX_CONFIG="${NIX_CONFIG-}"$'\nmax-jobs = 2\ncores = 4' # preserve existing settings
nix run .#fmt           # auto-format Nix files with Alejandra
nix run .#fmt -- --check
nix run .#update        # update all flake inputs, format, evaluate output tree
nix flake check --all-systems --allow-import-from-derivation
nix build --no-link .#devShells.x86_64-linux.default
nix shell --inputs-from . nixpkgs#python3 --command python3 tests/test_graphify_skill.py
# Optional: pass built directories containing SKILL.md and references/ to also
# check composed frontmatter, sidecars, reference targets and the real wrapper:
# ... tests/test_graphify_skill.py "$builtPiSkillDir" "$builtClaudeSkillDir" "$builtOpencodeSkillDir"
# Integration-only: tests/test_pi_mcp.mjs accepts a temporary HM manifest with
# homeDir, pi.path, packages.<name>.path and graphify.{path,sitePackages};
# run the core's Node 22 in that generated HOME
# under env -i PI_OFFLINE=1 in a private filesystem AND network namespace,
# exposing only /nix/store, the tests and that fixture, never live settings.
# tests/test_pi_cli_mcp.mjs <manifest> additionally waits for the actual bundled
# CLI to discover the combined generated Graphify/search/REA inventory over RPC,
# preserving settings/keybindings/models/MCP bytes (no prompts or REA tool calls).
# Optional manifest.rea.path in test_pi_mcp.mjs checks the REA skill and all255 installed
# catalog names too, without making REA tool calls.
# Also run pi-nix/tests/bundled-cli.mjs <pi-output> --existing-settings in
# the fixture HOME/cwd: it retains generated policy and temporarily adds a probe.
# REA matrix (tests/rea-module-matrix.nix) accepts caller-owned temporary inputs:
# nixpkgs, home-manager, pi-nix and graphify-nix. Evaluate x86_64-linux,
# aarch64-linux and aarch64-darwin to JSON, then:
python3 tests/test_rea_policy.py native.json arm-linux.json arm-darwin.json
# In the same private namespace only: tests/rea_activation_gate.py native.json
# tools.json tests generated sole-owner snippets with HM's real run helper,
# dry-run, enable/disable/Pi-off, private modes, conflicts and synthetic opacity.
# Build only generated files/skills/snippet dependencies, never a home generation.
nix develop            # installs staged-file Alejandra pre-commit hook
```

### Update coverage and ownership

`nix run .#update` runs `nix flake update`, the formatter, and `nix flake show`.
Currently `nixpkgs` is the only input; there are no additional owned source hashes,
package manifests, or dependency lockfiles. Tool dependencies (Nix, Git,
Alejandra, etc.) come from that input. The updater does **not** update Pi,
pi-vim, Pi extensions/search helpers, or Graphify source/dependency pins: those
belong to `pi-nix` and `graphify-nix`. Nor does it change model/policy defaults,
consumer locks, Home Manager, sops, or activated user configuration. Consumers
using `nixpkgs.follows` use their own nixpkgs revision instead of this lock.

`flake show` and `flake check` validate the local output tree, not a configured
Home Manager integration; this flake has no standalone Home Manager deployment.
After package-owner updates, the consumer must evaluate/build the combined Home
Manager configuration **without activation**, check stable Pi package links and
extension loading, and build all three composed Graphify skills (frontmatter,
references, Python site-packages alignment, wrapper and parser availability).
Smoke-test Graphify's CLI/Python/MCP paths and Pi's built-in MCP route in an
isolated environment without credentials. Load the CLI's actual built-in
factories, verify exactly one `/mcp` owner after Archimedes' actual lazy handler,
and exercise local initialize/list/get_node in cwd and `CLAUDE_PROJECT_DIR` modes.
Pi `1.0.0` sanitizes hyphens in tool names: the unchanged `web-search` server
exports `mcp__web_search__web_search`. A successful local flake check alone is not
evidence that those external packages work together.

Current private update (2026-11-18): the sole nixpkgs input advances to
`e21fec321d73511849707a7585e4ea155ee4bf40`. Native policy checks, all-system
evaluation and the Graphify skill-source check pass. Pi/Graphify remain owned by
their producer flakes; module defaults, settings, private-file ownership and
permissions are unchanged. REA integration tests follow its exact 255-entry
release catalog, without calling new tools or installing optional build-computer
backends. Pi1.5.2's canonical MCP naming function now comes from its same-host
`pi-mcp` workspace rather than the former coding-agent internal re-export.
Graphify0.9.112 exposes eleven source-bound tools (adding `triage_prs`); generated
fixtures check twelve Graphify/search tools or 267 with REA. No PR/network/REA
operation is invoked. Consumer-followed acceptance is source/ref-bound separately.
Push only private `chore/update-ai-tooling-2026-11-18`; no main/mirror publication
or activation. ArtCraft is held for this AI-only refresh.

Historical dependency/contract audit (2026-11-05): the sole nixpkgs input advances
to `13e53762c5afaf384d4614e94527a9ccfafe41d0`. No module defaults, model choices,
private credential handling, stable link ownership or MCP permissions change.
Package-owner tests pass against Pi1.5.0/Archimedes2.13.0/Graphify0.9.103 and the
REA6.8 compatible native bundle. Exact consumer-followed generated resources and
private feature refs are the downstream gate; rebuild/testing and later main/mirror
publication need operator approval. No activation is performed here.

Historical dependency/contract audit (2026-10-29): the supported ALL updater advances
sole nixpkgs input `f20cd90e28fe0403873f473b29e42662cd86e8c4` to
`e62746b0b472753ef019baceab6f1e2e52014980`. There are no other owned package pins.
REA policy remains default-off; existing model, context, media and package
selections are not changed. Generated-resource/runtime acceptance is against
fresh local Pi1.4.0/Archimedes2.12.0, Graphify0.9.97 and REA6.8.0 candidates;
published consumer refs/follows and host opt-ins remain the parent's separate
gate. No activation or full home/system/Craft generation build is implied.

Historical dependency/contract audit (2026-10-18): nixpkgs advances to
`f20cd90e28fe0403873f473b29e42662cd86e8c4`; no policy defaults or credentials
change. Pi1.3.0/Graphify0.9.92 build actual generated settings/keybindings,
context/MCP ownership and three composed skill/reference trees in an isolated
AI-only home. Native MCP initialize/list/graph_stats/get_node/empty-search and
actual CLI startup pass in cwd and CLAUDE_PROJECT_DIR modes with zero stderr.
Context/MCP helper checks pass. Configured video/new Craft binary integration
and full consumer generations are deferred to the operator; no activation occurs.

Historical dependency/contract audit (2026-10-08): the full updater rechecks the sole
nixpkgs input; it remains at `7dd199b0e2993e37b4775ed66b1c291699608c9f`.
There is no policy-source change. Pi 1.1.0/Graphify 0.9.80 integration must
retain OpenAI/`gpt-5.6-sol`/dark, compaction 32000/60000, `ctrl+e`, stable
package links, regular writable 0644 copies, conditional `+codemode` and explicit
override precedence; Sniper stays disabled. Acceptance checks the generated
resources, eleven canonical MCP tools in both root modes, settings restoration,
native background SDK lifecycle and the separate Unix handshake. Six Linux
Pi/OpenCode skill trees are checked; Darwin policy is recipe/evaluation-only.
No activation or authenticated-service acceptance is implied.

Dependency audit (2026-10-02, independent policy stage): the existing updater
completed once; the sole input, `nixpkgs`, advanced from
`b6c8664de9b6cc07fe5666a29f91884ba81197c4` to
`c9fe7d12cd78d1adcd12dd15e24432dde5b155a0`, matching the authoritative
[`nixpkgs-unstable` branch](https://api.github.com/repos/NixOS/nixpkgs/commits/nixpkgs-unstable)
at audit time. The channel and all policy sources remain unchanged; there are
no owned npm/PyPI pins or nested dependency locks. All-system flake evaluation
and the source-side skill regression passed; the x86_64-linux development shell
and both apps were realized with external temporary roots, without entering the
shell or activating Home Manager. Independent redacted Gitleaks and offline
TruffleHog scans cover the tracked candidate snapshot. This stage does not claim
compatibility with the October 2 package candidates: generated-resource and
installed-runtime contract checks follow the package-owner handoffs separately.

Pre-publication package-contract check (2026-10-02): a temporary Home Manager
fixture with completed local package overrides evaluated on all three supported
platforms. Native generated writable-copy sources, stable package links, MCP
wrapper and all three Graphify `0.9.74` skills/references were built and tested.
Pi `1.0.0` loaded these generated resources with zero host-peer package warnings,
errors or diagnostics. Native host module identity, standalone imports and
negative controls passed, as did the installed subagents preload/heavy-runner
boundary, inert child SDK lifecycle and separate Pi server Unix handshake.
No subagent task was dispatched.

The retained MCP regression checks the installed canonical naming function and
exact source-backed inventory: ten Graphify tools plus
`mcp__web_search__web_search`, all unique. Initialize/list, Graphify
`graph_stats`/`get_node` by label and node_id, and empty search passed in cwd and
`CLAUDE_PROJECT_DIR` modes. Archimedes `2.9`'s actual lazy handler ran; MCP remains
absent and builtin Pi retains sole `/mcp` ownership. The older-package guard and
clipboard-image/delegation exclusions remain unchanged.

The existing installed bundled CLI regression separately loaded generated
selection/preferences and passed RPC startup/shutdown with zero warnings,
restoring exact settings bytes; keybindings and MCP bytes stayed unchanged.
OpenAI/`gpt-5.6-sol`/dark/`ctrl+e` and enabled compaction with 32000 reserve and
60000 recent tokens were preserved. Installed wrappers/hooks were source-traced
before all runtime checks in private filesystem/network namespaces with cleared
environments, synthetic HOME/cwd and read-only Nix store, never live homes or
host sockets. Independent redacted Gitleaks and offline TruffleHog scans passed.
This is generated-resource/bundled-startup coverage, not full TUI, model/provider,
auth, browser/LSP, remote-service or hardware testing. Non-native platforms were
evaluated only; published consumer refs/follows still need downstream validation.

Dependency audit (2026-10-01, independent policy stage): the existing updater
completed; the sole input, `nixpkgs`, remains at
`b6c8664de9b6cc07fe5666a29f91884ba81197c4`, matching the authoritative
[`nixpkgs-unstable` branch](https://api.github.com/repos/NixOS/nixpkgs/commits/nixpkgs-unstable)
at audit time. There are no owned npm/PyPI pins or nested dependency locks.
All-system flake evaluation and the source-side skill regression passed; the
x86_64-linux development shell and both apps were realized with temporary roots,
without entering the shell or activating Home Manager.

Pre-publication package-contract check (2026-10-01): a temporary Home Manager
fixture with completed local package overrides evaluated on all three supported
platforms. Native generated settings, keybindings, package links, MCP wrapper and
all three Graphify `0.9.73` skills/references were built and tested. Pi `0.99.2`
loaded the composed resources with zero errors, diagnostics or host-peer package
warnings, including repaired remote-pi and rpiv-todo. The actual Archimedes `2.9`
lazy handler passed; installed source/component inventory confirms MCP is absent,
not that the historical MCP disabled gate executed. Image/delegation exclusions
and the older-package settings guard remain intact.

An in-memory SDK session initialized/listed both generated MCP servers and
discovered 11 unique tools. It exercised Graphify `graph_stats`/`get_node` (label
and node_id) and empty web search in both root modes. The installed bundled CLI
regression separately loaded the generated policy/resources, asserted sole
builtin `/mcp` ownership and RPC startup/shutdown, restored unchanged settings,
and emitted no warnings.
Both used private filesystem/network namespaces with no live home, host sockets,
credentials or prompts. This establishes bundled loader/startup coverage, not full
TUI/user workflows, model, browser/LSP, remote service or hardware behavior.
These are local pre-publication checks; published consumer refs/follows still
require downstream validation.

Dependency refresh (2026-09-30): the complete local input graph (`nixpkgs` only)
was updated from `0a3468a402c449992505b6a9fc5b06580141b750` to
`b6c8664de9b6cc07fe5666a29f91884ba81197c4`, matching the upstream
[`nixpkgs-unstable` branch](https://api.github.com/repos/NixOS/nixpkgs/commits/nixpkgs-unstable)
at audit time. The sidecar regression and all-system flake evaluation passed;
the x86_64-linux development shell and both apps were realized without entering
the shell or activating Home Manager.

Pre-publication package-contract check (2026-09-30): a temporary Home Manager
configuration with local package overrides evaluated on all three supported
platforms. On x86_64-linux it built all three composed Graphify `0.9.72` skills,
references, writable-copy sources, stable Pi package links and MCP wrapper.
The skill regression passed against these actual composed files. Pi `0.99.1`
and Archimedes `2.8.0` exposed a lazy-registration collision with builtin MCP;
the owner explicitly selected Pi's builtin route and disabled only Archimedes'
MCP component. The new `tests/test_pi_mcp.mjs` loads the CLI's real builtin
factories, exercises Archimedes' actual lazy gate and checks a single `/mcp`
owner. A real in-memory SDK session starts only the MCP/discovery lifecycle;
local initialize/list, 11 unique tools, Graphify `graph_stats` and
`get_node` (label and node_id), and empty web-search passed in both root modes.
The real `pi mcp list` diagnostic also passed. No prompts, credentials,
activation or live settings were used; unrelated extension lifecycles were
not started.

Historical only (fixed and rejected by the October 1 regression): the September
30 check retained two package metadata warnings: `remote-pi`
declares Pi core/TUI/typebox as dependencies, and `rpiv-todo` declares typebox
likewise. Local copies exist; Pi's extension loader supplies host aliases,
but native imports could bypass them. That run allowed these exact warnings;
the current regression requires zero warnings and zero loader errors. Standalone loading
also retains pi-subagents' host-detection/eager-tool warning.
This is **local pre-publication validation**, not published-ref consumer
validation or a non-native build. Effective consumer follows and final
published revisions still require the downstream checks described above.

Previous integration source audit (2026-09-05): published Pi `0.85.1`
([official docs/examples](https://github.com/earendil-works/pi/tree/d981de1229ef899957bbe968bc8dcda02a21f477/packages/coding-agent))
retains local package paths, settings, keybinding IDs and the commit-rule event
API. Graphifyy `0.9.54` ([PyPI source](https://pypi.org/project/graphifyy/0.9.54/))
retains the skill/reference layout and MCP entry point; its Python steps read
the sidecar initialized by our preamble. These are audit versions, not new pins
or claims about the consumer's installed versions. Newly offered upstream
extras/parsers are not automatically enabled or added to this module's options.

## Craft selections

The standalone Craft applications and their opt-in, sandboxed native MCP launcher remain available. [FigCraft's local MCP](docs/craft-video.md#general-module-badwateraiartcraft) requires explicit selection and does not connect to Figma or the running desktop editor. The retired Pi video workflow no longer installs a package, registers an MCP server, or creates media directories. No existing project, recording or cache is removed.

### Craft Anything (default off)

`badwater.ai.pi.craftAnything.enable = true` selects the exact producer GUI/CLI,
adds an explicit-only skill and declares a **connection-disabled** Pi MCP entry.
The command forces Clean room and exposes only eight exact reads through the
sole existing MCP owner; writes/provider/setup/unknown tools stay hidden.
Installation is not permission to inspect targets, share evidence, use accounts
or run rebuilds. [Configuration, permissions and checks](docs/craft-anything.md).
The suite registry includes seventeen apps; installing them does not select MCP
servers. FigCraft is not added to the default list of native companions.
