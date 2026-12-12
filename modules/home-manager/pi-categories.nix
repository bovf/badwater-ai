# Composable Pi package and capability subcategories.
# Setting <category>.all = true enables that category's default set via
# lib.mkDefault true, so any <category>.<item>.enable = false overrides it
# cleanly without lib.mkForce.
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
  # Kept in a deterministic order across subcategories.
  packageSpecs = [
    {
      group = "ui";
      item = "hunkReview";
      pkg = "hunk-review";
      inAll = true;
      desc = "Hunk diff review and extension skills";
    }
    {
      group = "ui";
      item = "openTui";
      pkg = "pi-open-tui";
      inAll = true;
      desc = "Open TUI layout (/open-tui)";
    }
    {
      group = "ui";
      item = "archimedes";
      pkg = "pi-archimedes";
      inAll = false;
      desc = "Archimedes TUI/tools suite (conflicts with openTui)";
    }

    {
      group = "session";
      item = "subagents";
      pkg = "pi-subagents";
      inAll = true;
      desc = "Subagent delegation extension, skills, and prompts";
    }
    {
      group = "session";
      item = "remotePi";
      pkg = "remote-pi";
      inAll = true;
      desc = "Remote Pi mobile control and local agent mesh";
    }
    {
      group = "workflow";
      item = "ponytail";
      pkg = "ponytail";
      inAll = true;
      desc = "Ponytail minimal-change mode and review skills";
    }
    {
      group = "session";
      item = "waitWhat";
      pkg = "pi-wait-what";
      inAll = true;
      desc = "pi-wait-what session helper";
    }

    {
      group = "dev";
      item = "lsp";
      pkg = "pi-lsp";
      inAll = true;
      desc = "LSP diagnostics and code actions (/lsp)";
    }
    {
      group = "dev";
      item = "chromeDevtools";
      pkg = "pi-chrome-devtools";
      inAll = true;
      desc = "Chrome DevTools extension (/chrome-devtools)";
    }

    {
      group = "session";
      item = "btw";
      pkg = "pi-btw";
      inAll = true;
      desc = "pi-btw side-question command (/btw)";
    }
    {
      group = "session";
      item = "goal";
      pkg = "pi-goal";
      inAll = true;
      desc = "pi-goal multi-turn objective mode (/goal)";
    }

    {
      group = "design";
      item = "tasteSkill";
      pkg = "taste-skill";
      inAll = true;
      desc = "Explicit frontend taste skill (1.59 GiB closure)";
    }
    {
      group = "design";
      item = "cook";
      pkg = "cook";
      inAll = true;
      desc = "Explicit cook visual skill (1.07 GiB closure)";
    }
    {
      group = "design";
      item = "appleDesign";
      pkg = "apple-design";
      inAll = true;
      desc = "Explicit Apple design reference skill";
    }

    {
      group = "workflow";
      item = "iHaveAdhd";
      pkg = "i-have-adhd";
      inAll = true;
      desc = "ADHD response-shaping mode extension and skill";
    }
    {
      group = "workflow";
      item = "specKit";
      pkg = "spec-kit";
      inAll = true;
      desc = "Spec Kit CLI and explicit planning skill";
    }
    {
      group = "workflow";
      item = "unslopAnything";
      pkg = "unslop-anything";
      inAll = true;
      desc = "Explicit unslop-anything skill";
    }
    {
      group = "workflow";
      item = "antiSlop";
      pkg = "anti-slop";
      inAll = true;
      desc = "Explicit anti-slop skill kit (2.24 GiB closure)";
    }
    {
      group = "workflow";
      item = "humanlayer";
      pkg = "humanlayer-skills";
      inAll = true;
      desc = "Explicit HumanLayer workflow skills";
    }

    {
      group = "creative";
      item = "raea";
      pkg = "raea";
      inAll = true;
      desc = "RAEA CLI and explicit skill (x86_64-linux, local-only)";
    }
    {
      group = "creative";
      item = "pixelcore";
      pkg = "pixelcore";
      inAll = true;
      desc = "PixelCore CLI and explicit skill (x86_64-linux)";
    }
    {
      group = "creative";
      item = "sculta";
      pkg = "sculta";
      inAll = true;
      desc = "Sculta CLI and explicit skill (x86_64-linux)";
    }
    {
      group = "creative";
      item = "charlesSkills";
      pkg = "charles-skills";
      inAll = true;
      desc = "26 explicit Charles skills (local-only)";
    }
  ];

  # Extra non-package items that delegate to existing badwater.ai.pi modules.
  extraDefaults = {
    ui = [];
    dev = ["commitRules" "graphify" "webSearch"];
    session = ["todo" "askUserQuestion"];
    workflow = [];
    design = [];
    creative = [];
  };

  groupDefaults = group:
    (map (s: s.item) (builtins.filter (s: s.group == group && s.inAll) packageSpecs))
    ++ extraDefaults.${group};

  groupOptions = group:
    {
      all = lib.mkEnableOption "all default items in the ${group} Pi category (override individual items with enable = false)";
    }
    // builtins.listToAttrs (map (s: {
      name = s.item;
      value = mkPkgOption s.desc;
    }) (builtins.filter (s: s.group == group) packageSpecs));

  enabledPackageSpecs = builtins.filter (s: cat.${s.group}.${s.item}.enable) packageSpecs;

  anyModuleToggle =
    cat.ui.vim.enable
    || cat.dev.commitRules.enable
    || cat.dev.graphify.enable
    || cat.dev.graphify.mcp.enable
    || cat.dev.webSearch.enable
    || cat.dev.webSearch.mcp.enable
    || cat.session.todo.enable
    || cat.session.askUserQuestion.enable
    || cat.session.rpivBtw.enable
    || cat.session.changelog.enable
    || cat.session.createHandoff.enable
    || cat.design.uxUiSkills.enable;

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

  allGroups = ["ui" "dev" "session" "workflow" "design" "creative"];
in {
  options.badwater.ai.pi.categories = {
    ui =
      groupOptions "ui"
      // {
        vim = mkToggle "pi-vim modal editor (opt-in only; not enabled by ui.all)";
      };

    dev =
      groupOptions "dev"
      // {
        commitRules = mkToggle "concise conventional commit instructions extension";
        graphify = {
          enable = lib.mkEnableOption "Graphify Pi skill (requires badwater.ai.graphify.enable)";
          mcp.enable = lib.mkEnableOption "Graphify Pi MCP server (opt-in only; not enabled by dev.all)";
        };
        webSearch = {
          enable = lib.mkEnableOption "DuckDuckGo pi-search CLI and skill";
          mcp.enable = lib.mkEnableOption "pi-search MCP server (opt-in only; not enabled by dev.all)";
        };
      };

    session =
      groupOptions "session"
      // {
        todo = mkToggle "RPIV todo extension (/todos, todo tool)";
        askUserQuestion = mkToggle "RPIV structured ask_user_question tool";
        rpivBtw = mkToggle "RPIV /btw extension (opt-in only; conflicts with session.btw)";
        changelog = mkToggle "RPIV explicit changelog skill (opt-in only)";
        createHandoff = mkToggle "RPIV explicit create-handoff skill (opt-in only)";
      };

    workflow = groupOptions "workflow";

    design =
      groupOptions "design"
      // {
        uxUiSkills = mkToggle "23 UX/UI agent skills and managed Chromium QA tools (Linux, opt-in only)";
      };

    creative = groupOptions "creative";
  };

  config = lib.mkMerge (
    # Expand each category's all = true into default enables for its non-conflicting defaults.
    (map (group:
      lib.mkIf cat.${group}.all {
        badwater.ai.pi.categories.${group} = lib.genAttrs (groupDefaults group) (_: {
          enable = lib.mkDefault true;
        });
      })
    allGroups)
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
            assertion = !(cat.ui.openTui.enable && cat.ui.archimedes.enable);
            message = "Choose one Pi TUI: categories.ui.openTui or categories.ui.archimedes, not both.";
          }
          {
            assertion = !cat.ui.openTui.enable || !(builtins.any (p: p.name == "pi-archimedes") pi.packages);
            message = "Cannot combine categories.ui.openTui with pi-archimedes in badwater.ai.pi.packages.";
          }
          {
            assertion = !cat.ui.archimedes.enable || !(builtins.any (p: p.name == "pi-open-tui") pi.packages);
            message = "Cannot combine categories.ui.archimedes with pi-open-tui in badwater.ai.pi.packages.";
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

          vim.modal.enable = lib.mkIf cat.ui.vim.enable (lib.mkDefault true);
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
            btw.enable = lib.mkIf cat.session.rpivBtw.enable (lib.mkDefault true);
            skills = {
              changelog.enable = lib.mkIf cat.session.changelog.enable (lib.mkDefault true);
              create-handoff.enable = lib.mkIf cat.session.createHandoff.enable (lib.mkDefault true);
            };
          };

          uxUiSkills.enable = lib.mkIf cat.design.uxUiSkills.enable (lib.mkDefault true);
        };
      })
    ]
  );
}
