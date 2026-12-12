# Composable Pi package and capability subcategories.
# Every active category's all = true enables 100% of that category's items via
# lib.mkDefault true, so any <category>.<item>.enable = false overrides it
# cleanly without lib.mkForce. Items moved out of daily use live under unused
# (still packaged, tested, and individually opt-in, never imported by default).
{
  config,
  lib,
  pkgs,
  ...
}: let
  pi = config.badwater.ai.pi;
  cat = pi.categories;

  mkPkgOption = desc: {
    enable = lib.mkEnableOption desc;
    package = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = null;
      description = "Optional package override for ${desc}. Defaults to the matching pkgs.piPackages entry when enabled.";
    };
  };

  mkToggle = desc: {
    enable = lib.mkEnableOption desc;
  };

  # Package-backed items mapped to their pkgs.piPackages descriptor name.
  packageSpecs = [
    # ui
    {
      group = "ui";
      item = "hunkReview";
      pkg = "hunk-review";
      desc = "Hunk diff review and extension skills";
    }
    {
      group = "ui";
      item = "openTui";
      pkg = "pi-open-tui";
      desc = "Open TUI layout (/open-tui)";
    }

    # session
    {
      group = "session";
      item = "subagents";
      pkg = "pi-subagents";
      desc = "Subagent delegation extension, skills, and prompts";
    }
    {
      group = "session";
      item = "remotePi";
      pkg = "remote-pi";
      desc = "Remote Pi mobile control and local agent mesh";
    }
    {
      group = "session";
      item = "waitWhat";
      pkg = "pi-wait-what";
      desc = "pi-wait-what session helper";
    }
    {
      group = "session";
      item = "btw";
      pkg = "pi-btw";
      desc = "pi-btw side-question command (/btw)";
    }
    {
      group = "session";
      item = "goal";
      pkg = "pi-goal";
      desc = "pi-goal multi-turn objective mode (/goal)";
    }

    # dev
    {
      group = "dev";
      item = "lsp";
      pkg = "pi-lsp";
      desc = "LSP diagnostics and code actions (/lsp)";
    }

    # workflow
    {
      group = "workflow";
      item = "ponytail";
      pkg = "ponytail";
      desc = "Ponytail minimal-change mode and review skills";
    }
    {
      group = "workflow";
      item = "iHaveAdhd";
      pkg = "i-have-adhd";
      desc = "ADHD response-shaping mode extension and skill";
    }
    {
      group = "workflow";
      item = "unslopAnything";
      pkg = "unslop-anything";
      desc = "Explicit unslop-anything skill";
    }
    {
      group = "workflow";
      item = "humanlayer";
      pkg = "humanlayer-skills";
      desc = "Explicit HumanLayer workflow skills (/skill:show-me)";
    }

    # frontend (Linux desktop web/browser tools)
    {
      group = "frontend";
      item = "chromeDevtools";
      pkg = "pi-chrome-devtools";
      desc = "Chrome DevTools extension (/chrome-devtools)";
    }

    # creative (x86_64-linux desktop creative tools)
    {
      group = "creative";
      item = "pixelcore";
      pkg = "pixelcore";
      desc = "PixelCore CLI and explicit skill (x86_64-linux)";
    }
    {
      group = "creative";
      item = "charlesSkills";
      pkg = "charles-skills";
      desc = "26 explicit Charles skills (local-only)";
    }

    # unused (maintained & tested in pi-nix, never imported unless opted in individually)
    {
      group = "unused";
      item = "appleDesign";
      pkg = "apple-design";
      desc = "Explicit Apple design reference skill";
    }
    {
      group = "unused";
      item = "antiSlop";
      pkg = "anti-slop";
      desc = "Explicit anti-slop skill kit (2.24 GiB closure)";
    }
    {
      group = "unused";
      item = "tasteSkill";
      pkg = "taste-skill";
      desc = "Explicit frontend taste skill (1.59 GiB closure)";
    }
    {
      group = "unused";
      item = "cook";
      pkg = "cook";
      desc = "Explicit cook visual skill (1.07 GiB closure)";
    }
    {
      group = "unused";
      item = "raea";
      pkg = "raea";
      desc = "RAEA CLI and explicit skill (x86_64-linux, local-only)";
    }
    {
      group = "unused";
      item = "sculta";
      pkg = "sculta";
      desc = "Sculta CLI and explicit skill (x86_64-linux)";
    }
    {
      group = "unused";
      item = "specKit";
      pkg = "spec-kit";
      desc = "Spec Kit CLI and explicit planning skill";
    }
    {
      group = "unused";
      item = "archimedes";
      pkg = "pi-archimedes";
      desc = "Archimedes TUI/tools suite (conflicts with openTui)";
    }
  ];

  # Active categories where all = true enables 100% of items in the category.
  activeGroups = ["ui" "dev" "session" "workflow" "frontend" "creative"];

  extraGroupItems = {
    ui = [];
    dev = ["commitRules" "graphify" "webSearch"];
    session = ["todo" "askUserQuestion"];
    workflow = [];
    frontend = [];
    creative = [];
  };

  groupDefaults = group:
    (map (s: s.item) (builtins.filter (s: s.group == group) packageSpecs))
    ++ extraGroupItems.${group};

  activeGroupOptions = group:
    {
      all = lib.mkEnableOption "all items in the ${group} Pi category (override any item with enable = false)";
    }
    // builtins.listToAttrs (map (s: {
      name = s.item;
      value = mkPkgOption s.desc;
    }) (builtins.filter (s: s.group == group) packageSpecs));

  unusedPkgOptions = builtins.listToAttrs (map (s: {
    name = s.item;
    value = mkPkgOption s.desc;
  }) (builtins.filter (s: s.group == "unused") packageSpecs));

  enabledPackageSpecs = builtins.filter (s: cat.${s.group}.${s.item}.enable) packageSpecs;

  anyModuleToggle =
    cat.dev.commitRules.enable
    || cat.dev.graphify.enable
    || cat.dev.graphify.mcp.enable
    || cat.dev.webSearch.enable
    || cat.dev.webSearch.mcp.enable
    || cat.session.todo.enable
    || cat.session.askUserQuestion.enable
    || cat.unused.uxUiSkills.enable
    || cat.unused.screenshot.enable
    || cat.unused.craftAnything.enable
    || cat.unused.changelog.enable
    || cat.unused.createHandoff.enable
    || cat.unused.rpivBtw.enable
    || cat.unused.vim.enable;

  anyEnabled = enabledPackageSpecs != [] || anyModuleToggle;

  # Evaluate pkgs.piPackages lazily only when a package-backed item needs it.
  needsRegistry = builtins.filter (s: cat.${s.group}.${s.item}.package == null) enabledPackageSpecs;
  registry =
    if needsRegistry == []
    then {}
    else pkgs.piPackages or {};

  missingPackages = builtins.filter (s: !(builtins.hasAttr s.pkg registry)) needsRegistry;

  resolvedPackages = map (s: let
    override = cat.${s.group}.${s.item}.package;
  in {
    name = s.pkg;
    package =
      if override != null
      then override
      else registry.${s.pkg}.package;
  }) (builtins.filter (s: cat.${s.group}.${s.item}.package != null || builtins.hasAttr s.pkg registry) enabledPackageSpecs);
in {
  options.badwater.ai.pi.categories = {
    ui = activeGroupOptions "ui";

    dev =
      activeGroupOptions "dev"
      // {
        commitRules = mkToggle "concise conventional commit instructions extension";
        graphify = {
          enable = lib.mkEnableOption "Graphify Pi skill (requires badwater.ai.graphify.enable)";
          mcp.enable = lib.mkEnableOption "Graphify Pi MCP server (separate from dev.all; stays off unless enabled)";
        };
        webSearch = {
          enable = lib.mkEnableOption "DuckDuckGo pi-search CLI and skill";
          mcp.enable = lib.mkEnableOption "pi-search MCP server (separate from dev.all; stays off unless enabled)";
        };
      };

    session =
      activeGroupOptions "session"
      // {
        todo = mkToggle "RPIV todo extension (/todos, todo tool)";
        askUserQuestion = mkToggle "RPIV structured ask_user_question tool";
      };

    workflow = activeGroupOptions "workflow";
    frontend = activeGroupOptions "frontend";
    creative = activeGroupOptions "creative";

    # Maintained and tested, never imported unless individually enabled.
    unused =
      unusedPkgOptions
      // {
        uxUiSkills = mkToggle "23 UX/UI agent skills and managed Chromium QA tools (Linux, 1.58 GiB)";
        screenshot = mkToggle "badwater-screenshot CLI, MCP, and skill (Linux, 2.76 GiB)";
        craftAnything = mkToggle "Craft Anything explicit skill and disabled-by-default MCP";
        changelog = mkToggle "RPIV explicit changelog skill";
        createHandoff = mkToggle "RPIV explicit create-handoff skill";
        rpivBtw = mkToggle "RPIV /btw extension (conflicts with session.btw)";
        vim = mkToggle "pi-vim modal editor";
      };
  };

  config = lib.mkMerge (
    (map (group:
      lib.mkIf cat.${group}.all {
        badwater.ai.pi.categories.${group} = lib.genAttrs (groupDefaults group) (_: {
          enable = lib.mkDefault true;
        });
      })
    activeGroups)
    ++ [
      (lib.mkIf anyEnabled {
        assertions = [
          {
            assertion = pi.enable;
            message = "badwater.ai.pi.categories selections require badwater.ai.pi.enable = true.";
          }
          {
            assertion = missingPackages == [];
            message = "Selected Pi category packages are unavailable in pkgs.piPackages on this platform: ${builtins.concatStringsSep ", " (map (s: s.pkg) missingPackages)}.";
          }
          {
            assertion = !(cat.ui.openTui.enable && cat.unused.archimedes.enable);
            message = "Choose one Pi TUI: categories.ui.openTui or categories.unused.archimedes, not both.";
          }
          {
            assertion = !cat.ui.openTui.enable || !(builtins.any (p: p.name == "pi-archimedes") pi.packages);
            message = "Cannot combine categories.ui.openTui with pi-archimedes in badwater.ai.pi.packages.";
          }
          {
            assertion = !cat.unused.archimedes.enable || !(builtins.any (p: p.name == "pi-open-tui") pi.packages);
            message = "Cannot combine categories.unused.archimedes with pi-open-tui in badwater.ai.pi.packages.";
          }
          {
            assertion = !cat.dev.graphify.mcp.enable || cat.dev.graphify.enable || pi.graphify.enable;
            message = "categories.dev.graphify.mcp.enable requires Graphify skill enablement.";
          }
          {
            assertion = !cat.dev.webSearch.mcp.enable || cat.dev.webSearch.enable || pi.webSearch.enable;
            message = "categories.dev.webSearch.mcp.enable requires webSearch enablement.";
          }
        ];

        badwater.ai.pi = {
          packages = resolvedPackages;

          vim.modal.enable = lib.mkIf cat.unused.vim.enable (lib.mkDefault true);
          settings.commitRules = lib.mkIf cat.dev.commitRules.enable (lib.mkDefault true);

          graphify = {
            enable = lib.mkIf cat.dev.graphify.enable (lib.mkDefault true);
            mcp.enable = lib.mkIf cat.dev.graphify.mcp.enable (lib.mkDefault true);
          };

          webSearch = {
            enable = lib.mkIf cat.dev.webSearch.enable (lib.mkDefault true);
            # Through categories, MCP stays explicit opt-in even when dev.all = true.
            mcp.enable = lib.mkIf (cat.dev.webSearch.enable || cat.dev.webSearch.mcp.enable) (lib.mkDefault cat.dev.webSearch.mcp.enable);
          };

          rpiv = {
            todo.enable = lib.mkIf cat.session.todo.enable (lib.mkDefault true);
            ask-user-question.enable = lib.mkIf cat.session.askUserQuestion.enable (lib.mkDefault true);
            btw.enable = lib.mkIf cat.unused.rpivBtw.enable (lib.mkDefault true);
            skills = {
              changelog.enable = lib.mkIf cat.unused.changelog.enable (lib.mkDefault true);
              create-handoff.enable = lib.mkIf cat.unused.createHandoff.enable (lib.mkDefault true);
            };
          };

          uxUiSkills.enable = lib.mkIf cat.unused.uxUiSkills.enable (lib.mkDefault true);
          screenshot.enable = lib.mkIf cat.unused.screenshot.enable (lib.mkDefault true);
          craftAnything.enable = lib.mkIf cat.unused.craftAnything.enable (lib.mkDefault true);
        };
      })
    ]
  );
}
