# badwater-ai

Home Manager modules for Pi, OpenCode, Graphify, REA, Storytold Craft applications, and KiCad workflows.

This flake owns declarative configuration policy only. Packages come from consumer overlays (`pi-nix`, `graphify-nix`, `artcraft-nix`, `kicad-pcb-workflow-nix`).

## Outputs

- `homeManagerModules.default` / `homeManagerModules.ai`
- `checks.<system>.{agy-cli-options,obscura-options,herdr-skills,pi-categories-options,pi-openai-context,pi-mcp-merge,rpiv-options,kicad-workflow-options}`
- `apps.<system>.{fmt,update}` and `devShells.<system>.default`

## Consumer setup

```nix
{
  inputs.badwater-ai = {
    url = "github:bovf/badwater-ai/main";
    inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

Import `inputs.badwater-ai.homeManagerModules.default` in Home Manager.

## Pi categories (`badwater.ai.pi.categories.*`)

Pi packages and module helpers are grouped into six active subcategories plus an `unused` bucket:

| Category | Items enabled by `all = true` |
| --- | --- |
| `ui` | `openTui`, `hunkReview` |
| `dev` | `lsp`, `commitRules`, `graphify` (CLI and skill), `webSearch` (CLI and skill) |
| `session` | `subagents`, `remotePi`, `todo`, `askUserQuestion`, `goal`, `btw`, `waitWhat` |
| `workflow` | `ponytail`, `iHaveAdhd`, `unslopAnything`, `antiSlop`, `humanlayer` |
| `frontend` | `chromeDevtools` |
| `creative` | `pixelcore`, `charlesSkills` |

Every active category's `<category>.all = true` sets `lib.mkDefault true` on 100% of its items, so `<category>.<item>.enable = false` overrides it cleanly without `lib.mkForce`. Override any package derivation with `<category>.<item>.package` (for example, WSL's `remote-pi` proxy).

Startup MCP flags (`dev.graphify.mcp.enable` and `dev.webSearch.mcp.enable`) stay separate from `dev.all`. Maintained items not imported into active homes live under `categories.unused` (`appleDesign`, `uxUiSkills`, `screenshot`, `tasteSkill`, `cook`, `raea`, `sculta`, `specKit`, `changelog`, `createHandoff`, `craftAnything`, `archimedes`, `rpivBtw`, `vim`) and can be opted back in one at a time.

```nix
badwater.ai.pi = {
  enable = true;
  theme = "dark";
  defaultProvider = "google";
  defaultModel = "gemini-4-neon";
  openai.maxContext = true;

  categories = {
    ui.all = true;
    dev = {
      all = true;
      webSearch.mcp.enable = true;
    };
    session.all = true;
    workflow.all = true;
  };
};
```

## Settings, MCP ownership, and models

Pi packages link to stable paths under `~/.pi/agent/nix-packages/<name>` instead of raw store paths. Settings and keybindings are writable copies refreshed on each Home Manager switch (external editor stays `ctrl+e`; enabling `pi-vim` uses Escape for normal mode and `ctrl+c` to interrupt). Selecting `pi-chrome-devtools` adds `defaultTools = ["+codemode"]` before merging `extraSettings`.

`badwaterPiMcp` is the sole activation writer for `~/.pi/agent/mcp.json`. It merges only managed server entries while preserving unrelated user servers, private file modes, and OAuth state, and fails closed on symlinks, hardlinks, or conflicting unmanaged names.

Set `defaultProvider` and `defaultModel` as a pair (supported providers: `anthropic`, `openai`, `google`). Credentials are never stored in Nix.

Enabling `badwater.ai.pi.openai.maxContext = true` consumes `pi-coding-agent.openaiCodexContextWindows` to merge 1,050,000-token context limits and 150,000-token compaction reserves into `~/.pi/agent/models.json` for the 11 reviewed OpenAI models (including `gpt-6.3-astra`) without touching other providers, pricing, output limits, or `auth.json`. Disabling it restores the original owned fields.

## Herdr skills

Choose which clients get the `herdr` and `herdr-core` guides. Each switch
defaults to false. For example, to add both skills to an existing Pi home:

```nix
badwater.ai.pi.herdr.enable = true;
```

| Switch under `badwater.ai` | Skill directory |
| --- | --- |
| `pi.herdr.enable` | `~/.pi/agent/skills` |
| `opencode.herdr.enable` | `$XDG_CONFIG_HOME/opencode/skills` |
| `claudeCode.herdr.enable` | `~/.claude/skills` |
| `hermes.herdr.enable` | `~/.hermes/skills` (default Hermes home) |
| `agyCli.herdr.enable` | `~/.gemini/config/skills` |

For managed clients, the client's own `enable` must also be true. Hermes is
external: its switch only links the guides. Install `herdr` and `hc` separately.
These switches don't configure session hooks, start services or grant access.

Use `/skill:herdr` inside a Herdr pane or `/skill:herdr-core` for `hc` in Pi.
Both guides set `disable-model-invocation: true`. Clients that ignore this
field may still offer them to the model.

## Optional integrations (all default off)

- [docs/gitlab.md](docs/gitlab.md): `badwater.ai.pi.gitlab` for the managed `glab` CLI, skill, and disabled-by-default native HTTP MCP entry.
- [docs/artcraft.md](docs/artcraft.md): `badwater.ai.artcraft` for injecting `artcraft-nix` GUI/CLI apps and sandboxed headless MCP companions (`craft-figcraft`, `craft-photocraft`).
- [docs/craft-anything.md](docs/craft-anything.md): `badwater.ai.pi.craftAnything` for the Clean-room, read-only, disabled-by-default Craft Anything MCP and skill.
- [docs/kicad-workflow.md](docs/kicad-workflow.md): `badwater.ai.kicadWorkflow` for KiCad CLI, Pi/OpenCode skills, and opt-in read-only project MCP.
- [docs/screenshot.md](docs/screenshot.md): `badwater.ai.pi.screenshot` for the Linux screenshot skill and passive MCP.
- [docs/ux-ui-skills.md](docs/ux-ui-skills.md): `badwater.ai.pi.uxUiSkills` for the 23 UX/UI skills and Linux Chromium QA runner.
- `badwater.ai.rea` and `badwater.ai.pi.rea`: `x86_64-linux` CLI, skill, and codemode stdio MCP for REA 7.1.0 (installation is not target or execution consent).
- `badwater.ai.graphify`: installs `graphify` and composes Pi, Claude Code, and OpenCode skill trees; optional `openaiKey.enable` reads a sops secret only inside the zsh `graphify` wrapper function.
- `badwater.ai.agyCli`: installs standalone `antigravity-cli` (`agy`) marked local-only, with self-updates disabled and no Pi bridge. Optional toggles mirror Pi's per-addon enable pattern under `~/.gemini/config/`: `herdr.enable` (`herdr` + `herdr-core` skills), `commitRules.enable` (global `plugins/badwater-commit-rules/rules/AGENTS.md` plugin), and `skills.{iHaveAdhd,ponytail,badwaterCoding,obscura}`.
- `badwater.ai.obscura`: installs Obscura (`pkgs.obscura`, Rust/V8 headless browser with `render` + `stealth`) and composes its Nix-aware skill for Pi (`badwater.ai.pi.obscura.enable`) and AGY CLI (`badwater.ai.agyCli.skills.obscura.enable`), with opt-in stdio MCP (`badwater.ai.pi.obscura.mcp.{enable,stealth,exposure}`, disabled by default).
- `badwater.ai.opencode`: sets OpenCode 2 CLI theme (`programs.opencode.cli.theme.name`), Graphify wiring, and optional Ollama model entries.

## Checking and updating

```bash
nix run .#fmt -- --check
nix flake check --no-write-lock-file --builders '' -L
nix flake check --no-write-lock-file --all-systems --no-build
nix run .#update   # updates this flake's nixpkgs input only
```

`nix flake check` validates option logic, MCP merge/conflict rules, OpenAI context merge/restore, RPIV assertions, and category defaults. Full integration tests (`tests/test_pi_mcp.mjs`, `tests/test_pi_cli_mcp.mjs`, `tests/test_graphify_skill.py`, and the module matrices) run with caller-supplied `pi-nix` and `graphify-nix` packages inside isolated namespaces.

## Mirrors

Private GitLab (`git@gitlab.dobryops.com:nix/badwater-ai.git`) is canonical. Protected `main` pushes mirror source only to `https://github.com/bovf/badwater-ai` and `https://codeberg.org/bovfbovf/badwater-ai` via `.gitlab-ci.yml`.
