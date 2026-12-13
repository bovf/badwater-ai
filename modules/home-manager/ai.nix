{
  config,
  lib,
  options,
  pkgs,
  ...
}: let
  cfg = config.badwater.ai;

  buildModel = _id: m:
    {name = m.name;}
    // lib.optionalAttrs (m.contextWindow != null && m.maxOutput != null) {
      limit = {
        context = m.contextWindow;
        output = m.maxOutput;
      };
    };

  ollamaProvider = lib.optionalAttrs cfg.opencode.ollama.enable {
    ollama = {
      npm = "@ai-sdk/openai-compatible";
      name = "Ollama (local)";
      options = {
        baseURL = "${cfg.opencode.ollama.host}/v1";
        # @ai-sdk/openai-compatible requires a non-empty apiKey even when
        # the upstream doesn't use one.
        apiKey = "ollama";
      };
      models = lib.mapAttrs buildModel cfg.opencode.ollama.models;
    };
  };

  openCodePackage = config.programs.opencode.package;
  openCode2 = options.programs.opencode ? cli && (openCodePackage == null || lib.versionAtLeast (lib.getVersion openCodePackage) "2.0.0");

  piExtensions = lib.optionals cfg.pi.vim.modal.enable ["${cfg.pi.vim.modal.package}"];

  piPackagePaths = map (pkg: "${config.home.homeDirectory}/.pi/agent/nix-packages/${pkg.name}") cfg.pi.packages;

  piPackageFiles = builtins.listToAttrs (map (pkg: {
      name = ".pi/agent/nix-packages/${pkg.name}";
      value.source = pkg.package;
    })
    cfg.pi.packages);

  openaiContextWindows =
    if cfg.pi.enable && cfg.pi.openai.maxContext && cfg.pi.package != null
    then cfg.pi.package.openaiCodexContextWindows or {}
    else {};
  openaiContextOverrides = lib.mapAttrs (_: contextWindow: {inherit contextWindow;}) openaiContextWindows;
  openaiContexts = lib.genAttrs ["openai" "openai-codex"] (_: {modelOverrides = openaiContextOverrides;});
  openaiCompaction = builtins.listToAttrs (lib.concatMap (provider:
    map (model: {
      name = "${provider}/${model}";
      value.reserveTokens = 150000;
    }) (builtins.attrNames (lib.filterAttrs (_: window: window > 272000) openaiContextWindows))) ["openai" "openai-codex"]);

  piSettings = lib.filterAttrs (_: v: v != null) (
    {
      theme = cfg.pi.theme;
      defaultProvider = cfg.pi.defaultProvider;
      defaultModel = cfg.pi.defaultModel;
    }
    // lib.optionalAttrs (piExtensions != []) {
      extensions = piExtensions;
    }
    // lib.optionalAttrs (piPackagePaths != []) {
      packages = piPackagePaths;
    }
    // lib.optionalAttrs cfg.pi.vim.modal.enable {
      piVim = cfg.pi.vim.modal.settings;
    }
    // lib.optionalAttrs ((builtins.any (pkg: pkg.name == "pi-chrome-devtools") cfg.pi.packages) || hasCodemodeServers) {
      # Chrome's codemode capabilities must work before background MCP connects.
      defaultTools = ["+codemode"];
    }
    // cfg.pi.extraSettings
    // lib.optionalAttrs cfg.pi.openai.maxContext {
      compaction = lib.recursiveUpdate {modelOverrides = openaiCompaction;} (cfg.pi.extraSettings.compaction or {});
    }
    // lib.optionalAttrs (builtins.any (pkg: pkg.name == "pi-archimedes") cfg.pi.packages) {
      # Older Archimedes registers /mcp lazily; 2.9 removes that component.
      # Retain the compatibility guard, preserving other plugin settings.
      "archimedes.mcp" = (cfg.pi.extraSettings."archimedes.mcp" or {}) // {enabled = false;};
    }
  );

  piKeybindings =
    lib.optionalAttrs cfg.pi.vim.modal.enable {
      # Free Esc for normal-mode entry under pi-vim; ctrl+c stays as interrupt.
      "app.interrupt" = ["ctrl+c"];
    }
    // lib.optionalAttrs cfg.pi.enable {
      # ctrl+g (pi's default) collides with zellij's lock-toggle; alt+e is a
      # macOS dead key. ctrl+e is free in pi/zellij/ghostty/macOS.
      "app.editor.external" = ["ctrl+e"];
    };

  graphifyPkg = cfg.graphify.package.override {extras = cfg.graphify.extras;};

  # The upstream skill.md tries to bootstrap graphify via uv/pip/venv if the
  # graphify binary's shebang isn't a Python interpreter — which fails on our
  # bash-launcher Nix wrapper. This preamble tells the agent the install is
  # already done and which imperative paths must not be taken.
  graphifySkillPreamble = pkgs.writeText "graphify-skill-preamble.md" ''
    # ⚠ Read this BEFORE running anything from the rest of this skill

    **System context (added by the badwater-ai Home Manager module):**

    - source: graphify-nix flake (declarative package/module)
    - system: ${pkgs.stdenv.hostPlatform.system}
    - user: ${config.home.username}
    - graphify_install: graphify-nix overlay (overlays/graphify/) — NOT pip, uv, or pipx
    - graphify_version: ${graphifyPkg.version} + local nix-support.patch
    - graphify_binary: ${graphifyPkg}/bin/graphify
    - graphify_python: ${graphifyPkg}/bin/graphify-python (Python interpreter with graphify importable — use for `python -c ...` steps)
    - extras: ${builtins.concatStringsSep ", " cfg.graphify.extras}

    Graphify is **already installed** on this machine via the `graphify-nix`
    Nix overlay. The binary is on PATH at `graphify`; verify with
    `command -v graphify` → `${graphifyPkg}/bin/graphify`.

    ## DO NOT run any of these — they would create a parallel imperative install that bypasses the Nix closure

    - `uv tool install graphifyy` (any variant)
    - `pip install graphifyy` (with or without `--user`, `--break-system-packages`, `--upgrade`)
    - `python -m venv graphify-out/.venv && … pip install …`
    - `pipx install graphifyy`
    - `npm install`, `brew install`, etc.

    ## Why the upstream Step 1 bootstrap fails here

    Upstream skill.md tries to detect a Python interpreter via the graphify
    binary's shebang. Our Nix wrapper's shebang is
    `#! /nix/store/.../bash -e` (a bash launcher, not a Python one), and the
    bootstrap's regex (`*[!a-zA-Z0-9/_.@-]*`) rejects on the literal space
    before `-e`. It then falls through to imperative installers. **Skip the
    entire Step 1 block.**

    ## What to do instead

    **For CLI work** — most of the skill's actions — call `graphify`
    directly. It's a real binary on PATH:

    ```bash
    graphify --version
    graphify extract <path>
    graphify query "<question>"
    graphify path "A" "B"
    graphify update <path>
    ```

    **If a step requires the Python API** (e.g. `python -c "from graphify.detect import detect; …"`),
    initialize the upstream sidecars before Step 2, replacing `INPUT_PATH`
    with the actual local scan path (after Step 0 for URLs):

    ```bash
    PYTHON="${graphifyPkg}/bin/graphify-python"
    GRAPHIFY_ROOT=$(cd -- "INPUT_PATH" && pwd) || exit 1
    mkdir -p graphify-out
    printf '%s\n' "$PYTHON" > graphify-out/.graphify_python
    printf '%s\n' "$GRAPHIFY_ROOT" > graphify-out/.graphify_root
    ```

    Store the **wrapper path**, not Python's `sys.executable`: subsequent
    `$(cat graphify-out/.graphify_python)` invocations need its Nix environment.
    This replaces only Step 1's local bookkeeping, never its installers.

    `graphify-python` is a regular Python interpreter (`python3 -c "…"`, `-m`,
    interactive REPL — all work normally) with graphify and every tree-sitter
    parser in its closure preloaded onto `sys.path`. Skill steps that do
    `$PYTHON -c "from graphify.detect import detect; detect(Path('.'))"` will
    work as-is once you point `$PYTHON` at this binary.

    Do NOT use `${graphifyPkg}/bin/.graphify-wrapped` for Python-API
    invocations — that wrapper unconditionally calls
    `graphify.__main__.main()` regardless of args.

    ## If `graphify` is missing from PATH

    **STOP.**

    ## What's actually in the Nix closure

    - graphifyy ${graphifyPkg.version} (PyPI sdist + `overlays/graphify/nix-support.patch`
      which adds `extract_nix` for `.nix` files; Terraform/HCL support is upstream)
    - Tree-sitter Python bindings for: python, javascript, typescript, java,
      groovy, c, cpp, ruby, c-sharp, kotlin, scala, php, lua, swift, json,
      rust, **nix**, **hcl** (terraform/opentofu/terragrunt)
    - Extras: ${builtins.concatStringsSep ", " cfg.graphify.extras}

    ## What's NOT in the closure

    Tree-sitter parsers not packaged by this overlay: go, zig, powershell,
    elixir, objc, julia, verilog, fortran, bash, dm, vbnet, r, erlang, solidity.
    Graphify has AST extractors
    for them, but those extractors report a missing grammar until it is packaged.

    ---

    # Upstream graphify skill manifest follows — Step 1 is OBSOLETE on this system, skip directly to Step 2
  '';

  graphifyComposedSkill = upstreamRelPath:
    pkgs.runCommand
    "graphify-skill-${builtins.replaceStrings ["."] ["-"] upstreamRelPath}.md"
    {}
    ''
      upstream=${graphifyPkg}/${pkgs.python3.sitePackages}/graphify/${upstreamRelPath}
      # Inject the preamble after the upstream YAML frontmatter (between
      # the two `---` lines) so the parser still sees name/description first.
      second=$(grep -n '^---$' "$upstream" | sed -n '2p' | cut -d: -f1)
      if [ -z "$second" ]; then
        cat ${graphifySkillPreamble} "$upstream" > $out
      else
        head -n "$second" "$upstream" > $out
        printf '\n' >> $out
        cat ${graphifySkillPreamble} >> $out
        printf '\n' >> $out
        tail -n "+$((second + 1))" "$upstream" >> $out
      fi
    '';

  graphifyMcpCommand = pkgs.writeShellScript "graphify-mcp" ''
    exec ${graphifyPkg}/bin/graphify-python -m graphify.serve \
      "''${CLAUDE_PROJECT_DIR:-$PWD}/graphify-out/graph.json"
  '';

  graphifyMcpEntry = {
    command = "${graphifyMcpCommand}";
    args = [];
  };

  claudeGraphifyMcpEntry = {type = "stdio";} // graphifyMcpEntry;

  webSearchMcpEntry = {
    command = "${cfg.pi.webSearch.mcpPackage}/bin/pi-search-mcp";
    args = [];
  };

  claudeSettings = cfg.claudeCode.settings;

  builtinPiServers =
    lib.optionalAttrs cfg.pi.graphify.mcp.enable {graphify = graphifyMcpEntry;}
    // lib.optionalAttrs (cfg.pi.webSearch.enable && cfg.pi.webSearch.mcp.enable) {web-search = webSearchMcpEntry;};
  enabledPiServers = builtinPiServers // cfg.pi.mcpServers;
  hasCodemodeServers = builtins.any (s:
    (s.exposure or "codemode")
    == "codemode"
    || (builtins.isAttrs (s.toolExposure or {}) && builtins.any (mode: mode == "codemode") (builtins.attrValues (s.toolExposure or {})))) (builtins.attrValues cfg.pi.mcpServers);
  piMcpServers = {
    mcpServers = lib.optionalAttrs cfg.pi.enable enabledPiServers;
    legacyServers =
      lib.optionalAttrs (cfg.graphify.enable && cfg.graphify.package != null) {graphify = graphifyMcpEntry;}
      // lib.optionalAttrs (cfg.pi.webSearch.mcpPackage != null) {web-search = webSearchMcpEntry;};
  };

  piCommitRulesExtension = pkgs.writeText "badwater-commit-rules.ts" ''
    import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

    export default function (pi: ExtensionAPI) {
      pi.on("before_agent_start", async (event) => ({
        systemPrompt: event.systemPrompt + `

    Commit rules:
    - Use concise conventional commit subjects when creating commits.
    - Keep commit messages to one subject line or at most 1-2 sentences.
    - Do not add Co-authored-by, Signed-off-by, or other co-author/signature trailers.
    `,
      }));
    }
  '';

  piWebSearchSkill = pkgs.writeText "pi-search-skill.md" ''
    ---
    name: web-search
    description: "Search the web via DuckDuckGo. Use when the user asks a factual question whose answer might be outside the agent's training data — release notes, current versions, recent events, API docs that may have changed."
    ---

    # web-search (DuckDuckGo)

    Two equivalent invocations — pick whichever your runtime supports:

    ## MCP tool (Pi's built-in MCP support)

    Pi's CLI reads `~/.pi/agent/mcp.json`. The tool is
    `mcp__web_search__web_search` with `query` and `max_results` arguments;
    use Pi's codemode discovery with the default MCP exposure. SDK sessions
    must explicitly load the built-in extensions. Archimedes' MCP component
    is disabled to avoid duplicate connections and `/mcp` commands.

    ## CLI (always available)

    ```bash
    pi-search "<query>"            # 10 results, JSON
    pi-search --max 20 "<query>"
    ```

    JSON shape: a list of `{title, url, abstract}` objects. Parse with `jq` if
    needed:

    ```bash
    pi-search "nix flake check usage" | jq -r '.[] | "\(.title)\n  \(.url)\n  \(.abstract)\n"'
    ```

    ## Constraints

    - DuckDuckGo, not Google. Some technical queries land on different top
      results — try rephrasing if the first 10 aren't useful.
    - No API key, no quota, but also no SLA — if `pi-search` returns
      non-zero, retry once and then surface the failure to the user
      rather than fabricating results.
    - Do NOT use this to fetch full page contents; it returns search
      result metadata only. Use `bash` + `curl` if you need a specific URL.
  '';
in {
  imports = [
    ./options.nix
    ./pi-categories.nix
    ./agy-cli.nix
    ./obscura.nix
    ./herdr-skills.nix
    ./rpiv.nix
    ./rea.nix
    ./kicad-workflow.nix
    ./gitlab.nix
    ./screenshot.nix
    ./artcraft.nix
    ./craft-anything.nix
    ./ux-ui-skills.nix
  ];

  config = lib.mkMerge [
    (lib.mkIf cfg.opencode.enable {
      programs.opencode =
        {
          enable = true;
          settings.provider = ollamaProvider;
          tui = lib.mkIf (!openCode2) {theme = cfg.opencode.theme;};
        }
        // lib.optionalAttrs (options.programs.opencode ? cli) {
          cli = lib.mkIf openCode2 {theme.name = cfg.opencode.theme;};
        };

      home.shellAliases = lib.mkIf cfg.opencode.ollama.enable {
        ollama-start = ''
          if systemctl is-active --quiet ollama.service; then
            echo "ollama is already running"
          else
            systemctl start ollama.service && echo "ollama started"
          fi
        '';
        ollama-stop = ''
          if systemctl is-active --quiet ollama.service; then
            systemctl stop ollama.service && echo "ollama stopped"
          else
            echo "ollama is not running"
          fi
        '';
        ollama-status = "systemctl status ollama.service --no-pager -l";
      };
    })

    (lib.mkIf cfg.claudeCode.enable {
      home.packages = [cfg.claudeCode.package];
      home.sessionVariables = lib.mkIf cfg.claudeCode.noFlicker {
        CLAUDE_CODE_NO_FLICKER = "1";
      };
    })

    (lib.mkIf cfg.pi.enable {
      # Only selected packages may opt their companion CLI into this Pi home.
      home.packages = [cfg.pi.package] ++ lib.concatMap (p: p.package.piHomePackages or []) cfg.pi.packages;
      home.file = piPackageFiles;

      # Activation copy (not home.file symlink) — pi mutates settings.json at
      # runtime via /settings, and a read-only symlink would break it.
      # Re-applied each switch, so runtime tweaks get clobbered.
      home.activation.badwaterPiSettings = config.lib.dag.entryAfter ["writeBoundary"] ''
        install -Dm644 ${pkgs.writeText "pi-settings.json" (builtins.toJSON piSettings)} \
          "$HOME/.pi/agent/settings.json"
      '';
    })

    (lib.mkIf cfg.graphify.enable {
      home.packages = [graphifyPkg];
    })

    (lib.mkIf (cfg.graphify.enable && cfg.graphify.openaiKey.enable) {
      sops.secrets.${cfg.graphify.openaiKey.secretName} = {};
      programs.zsh.initContent = lib.mkAfter ''
        graphify() {
          local _kp=${lib.escapeShellArg config.sops.secrets.${cfg.graphify.openaiKey.secretName}.path}
          if [ -r "$_kp" ]; then
            OPENAI_API_KEY="$(cat "$_kp")" command graphify "$@"
          else
            command graphify "$@"
          fi
        }
      '';
    })

    (lib.mkIf cfg.claudeCode.graphify.enable {
      home.file.".claude/skills/graphify/SKILL.md".source =
        graphifyComposedSkill "skill.md";
      home.file.".claude/skills/graphify/references".source = "${graphifyPkg}/${pkgs.python3.sitePackages}/graphify/skills/claude/references";
    })

    (lib.mkIf cfg.opencode.graphify.enable {
      home.file.".config/opencode/skills/graphify/SKILL.md".source =
        graphifyComposedSkill "skill-opencode.md";
      home.file.".config/opencode/skills/graphify/references".source = "${graphifyPkg}/${pkgs.python3.sitePackages}/graphify/skills/opencode/references";
    })

    (lib.mkIf cfg.pi.graphify.enable {
      home.file.".pi/agent/skills/graphify/SKILL.md".source =
        graphifyComposedSkill "skill-pi.md";
      home.file.".pi/agent/skills/graphify/references".source = "${graphifyPkg}/${pkgs.python3.sitePackages}/graphify/skills/pi/references";
    })

    (lib.mkIf (cfg.pi.enable && cfg.pi.webSearch.enable) {
      home.packages = [cfg.pi.webSearch.package] ++ lib.optional cfg.pi.webSearch.mcp.enable cfg.pi.webSearch.mcpPackage;
      home.file.".pi/agent/skills/web-search/SKILL.md".source = piWebSearchSkill;
    })

    (lib.mkIf (cfg.pi.enable && cfg.pi.settings.commitRules) {
      home.file.".pi/agent/extensions/badwater-commit-rules.ts".source = piCommitRulesExtension;
    })

    (lib.mkIf (cfg.claudeCode.enable && cfg.claudeCode.settings != {}) {
      home.activation.badwaterClaudeSettings = config.lib.dag.entryAfter ["writeBoundary"] ''
        install -Dm644 ${pkgs.writeText "claude-settings.json" (builtins.toJSON claudeSettings)} \
          "$HOME/.claude/settings.json"
      '';
    })

    (lib.mkIf (cfg.claudeCode.enable && cfg.claudeCode.graphify.mcp.enable) {
      home.activation.badwaterClaudeMcp = config.lib.dag.entryAfter ["writeBoundary"] ''
        desired=${lib.escapeShellArg (builtins.toJSON claudeGraphifyMcpEntry)}
        if ! ${pkgs.jq}/bin/jq -e --argjson desired "$desired" \
          '.mcpServers.graphify == $desired' "$HOME/.claude.json" >/dev/null 2>&1; then
          if ${pkgs.jq}/bin/jq -e '.mcpServers.graphify' "$HOME/.claude.json" >/dev/null 2>&1; then
            ${cfg.claudeCode.package}/bin/claude mcp remove --scope user graphify
          fi
          ${cfg.claudeCode.package}/bin/claude mcp add-json --scope user graphify "$desired"
        fi
      '';
    })

    (lib.mkIf (cfg.claudeCode.enable && !cfg.claudeCode.graphify.mcp.enable) {
      home.activation.badwaterClaudeMcp = config.lib.dag.entryAfter ["writeBoundary"] ''
        if ${pkgs.jq}/bin/jq -e '.mcpServers.graphify' "$HOME/.claude.json" >/dev/null 2>&1; then
          ${cfg.claudeCode.package}/bin/claude mcp remove --scope user graphify
        fi
      '';
    })

    (lib.mkIf cfg.claudeCode.enable {
      home.activation.badwaterClaudeKeybindings = config.lib.dag.entryAfter ["writeBoundary"] ''
        install -Dm644 ${pkgs.writeText "claude-keybindings.json" (builtins.toJSON cfg.claudeCode.keybindings)} \
          "$HOME/.claude/keybindings.json"
      '';
    })

    (lib.mkIf (cfg.opencode.enable && cfg.opencode.graphify.mcp.enable) {
      programs.opencode.settings.mcp.graphify = {
        type = "local";
        command = [graphifyMcpEntry.command] ++ graphifyMcpEntry.args;
        enabled = true;
      };
    })

    {
      # Restore only previously owned context fields when the option or Pi is disabled.
      home.activation.badwaterPiOpenaiContext = config.lib.dag.entryAfter ["writeBoundary"] ''
        if ${
          if openaiContextWindows != {}
          then "true"
          else "false"
        } || [ -e "$HOME/.pi/agent/badwater-openai-context-owned.json" ]; then
          run ${pkgs.python3}/bin/python3 ${./pi-openai-context.py} \
            ${pkgs.writeText "pi-openai-context.json" (builtins.toJSON (
          if openaiContextWindows == {}
          then {}
          else openaiContexts
        ))} \
            "$HOME/.pi/agent/models.json" "$HOME/.pi/agent/badwater-openai-context-owned.json"
        fi
      '';

      # One owner also reconciles disablement, without touching credentials/media or unrelated servers.
      home.activation.badwaterPiMcp = config.lib.dag.entryAfter ["writeBoundary"] ''
        run ${pkgs.python3}/bin/python3 ${./pi-mcp-merge.py} \
          ${pkgs.writeText "pi-mcp.json" (builtins.toJSON piMcpServers)} \
          "$HOME/.pi/agent/mcp.json" "$HOME/.pi/agent/badwater-mcp-owned.json"
      '';
    }

    (lib.mkIf cfg.pi.enable {
      home.activation.badwaterPiKeybindings = config.lib.dag.entryAfter ["writeBoundary"] ''
        install -Dm644 ${pkgs.writeText "pi-keybindings.json" (builtins.toJSON piKeybindings)} \
          "$HOME/.pi/agent/keybindings.json"
      '';
    })

    {
      assertions = [
        {
          assertion = !cfg.pi.enable || !cfg.pi.openai.maxContext || openaiContextWindows != {};
          message = "badwater.ai.pi.openai.maxContext requires pi-nix's reviewed openaiCodexContextWindows package metadata.";
        }
        {
          assertion = lib.intersectLists (builtins.attrNames builtinPiServers) (builtins.attrNames cfg.pi.mcpServers) == [];
          message = "Additional Pi MCP servers must not replace enabled managed Graphify/web-search identities.";
        }
        {
          assertion = let
            names = builtins.attrNames enabledPiServers;
            normalized = map (builtins.replaceStrings ["-"] ["_"]) names;
          in
            lib.all (n: builtins.match "[A-Za-z0-9_-]+" n != null) names && builtins.length (lib.unique normalized) == builtins.length names;
          message = "Pi MCP server names must be valid and unique after builtin '-'/'_' normalization.";
        }
        {
          assertion = lib.all (import ./pi-mcp-schema.nix {inherit lib;}) (builtins.attrValues cfg.pi.mcpServers);
          message = "Additional Pi MCP servers require mutually exclusive absolute stdio or HTTPS/loopback HTTP transports, no URL credentials/query/fragment or managed HTTP auth, and supported builtin exposure.";
        }
        {
          assertion = !cfg.pi.enable || !hasCodemodeServers || !(cfg.pi.extraSettings ? defaultTools) || (builtins.isList cfg.pi.extraSettings.defaultTools && lib.any (t: t == "+codemode" || t == "codemode") cfg.pi.extraSettings.defaultTools);
          message = "Codemode MCP exposure requires Pi's codemode tool. Preserve your explicit defaultTools choice: add +codemode or choose deferred/direct exposure.";
        }
        {
          assertion = !cfg.claudeCode.enable || cfg.claudeCode.package != null;
          message = "badwater.ai.claudeCode.enable requires badwater.ai.claudeCode.package to be set.";
        }
        {
          assertion = !cfg.pi.enable || cfg.pi.package != null;
          message = "badwater.ai.pi.enable requires badwater.ai.pi.package to be set.";
        }
        {
          assertion = !cfg.pi.vim.modal.enable || cfg.pi.vim.modal.package != null;
          message = "badwater.ai.pi.vim.modal.enable requires badwater.ai.pi.vim.modal.package to be set.";
        }
        {
          assertion = !cfg.pi.webSearch.enable || (cfg.pi.webSearch.package != null && (!cfg.pi.webSearch.mcp.enable || cfg.pi.webSearch.mcpPackage != null));
          message = "badwater.ai.pi.webSearch.enable requires badwater.ai.pi.webSearch.package (and mcpPackage when webSearch.mcp.enable is true).";
        }
        {
          assertion = !cfg.graphify.enable || cfg.graphify.package != null;
          message = "badwater.ai.graphify.enable requires badwater.ai.graphify.package to be set.";
        }
        {
          assertion = !cfg.claudeCode.graphify.enable || cfg.graphify.enable;
          message = "badwater.ai.claudeCode.graphify.enable requires badwater.ai.graphify.enable = true.";
        }
        {
          assertion = !cfg.opencode.graphify.enable || cfg.graphify.enable;
          message = "badwater.ai.opencode.graphify.enable requires badwater.ai.graphify.enable = true.";
        }
        {
          assertion = !cfg.pi.graphify.enable || cfg.graphify.enable;
          message = "badwater.ai.pi.graphify.enable requires badwater.ai.graphify.enable = true.";
        }
        {
          assertion =
            !cfg.claudeCode.graphify.mcp.enable
            || (cfg.graphify.enable && builtins.elem "mcp" cfg.graphify.extras);
          message = "badwater.ai.claudeCode.graphify.mcp.enable requires badwater.ai.graphify.enable and \"mcp\" in badwater.ai.graphify.extras.";
        }
        {
          assertion =
            !cfg.opencode.graphify.mcp.enable
            || (cfg.graphify.enable && builtins.elem "mcp" cfg.graphify.extras);
          message = "badwater.ai.opencode.graphify.mcp.enable requires badwater.ai.graphify.enable and \"mcp\" in badwater.ai.graphify.extras.";
        }
        {
          assertion =
            !cfg.pi.graphify.mcp.enable
            || (cfg.graphify.enable && builtins.elem "mcp" cfg.graphify.extras);
          message = "badwater.ai.pi.graphify.mcp.enable requires badwater.ai.graphify.enable and \"mcp\" in badwater.ai.graphify.extras.";
        }
      ];
    }
  ];
}
