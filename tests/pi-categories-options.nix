# Pure module evaluation tests for badwater.ai.pi.categories (no Home Manager activation).
{lib}: let
  allPkgNames = [
    "hunk-review"
    "pi-open-tui"
    "pi-archimedes"
    "pi-subagents"
    "remote-pi"
    "ponytail"
    "pi-wait-what"
    "pi-lsp"
    "pi-chrome-devtools"
    "pi-btw"
    "pi-goal"
    "taste-skill"
    "cook"
    "apple-design"
    "i-have-adhd"
    "spec-kit"
    "unslop-anything"
    "anti-slop"
    "humanlayer-skills"
    "raea"
    "pixelcore"
    "sculta"
    "charles-skills"
    "rpiv-todo"
    "rpiv-btw"
    "rpiv-ask-user-question"
    "rpiv-skill-changelog"
    "rpiv-skill-create-handoff"
  ];
  mkRegistry = names:
    lib.genAttrs names (name: {
      inherit name;
      package = {
        type = "derivation";
        inherit name;
        outPath = "/nix/store/00000000000000000000000000000000-${name}";
      };
    });
  fullRegistry = mkRegistry allPkgNames;
  customRemote = {
    type = "derivation";
    name = "remote-pi-wsl-proxy";
    outPath = "/nix/store/00000000000000000000000000000000-remote-pi-wsl-proxy";
  };

  run = packages: piCfg: let
    c =
      (lib.evalModules {
        specialArgs.pkgs = {
          piPackages = packages;
          stdenv.hostPlatform.isLinux = true;
        };
        modules = [
          ../modules/home-manager/pi-categories.nix
          ../modules/home-manager/rpiv.nix
          {
            options = {
              badwater.ai.pi = {
                enable = lib.mkEnableOption "Pi";
                packages = lib.mkOption {
                  type = lib.types.listOf lib.types.attrs;
                  default = [];
                };
                vim.modal.enable = lib.mkEnableOption "vim";
                settings.commitRules = lib.mkOption {
                  type = lib.types.bool;
                  default = false;
                };
                graphify = {
                  enable = lib.mkEnableOption "graphify";
                  mcp.enable = lib.mkEnableOption "graphify mcp";
                };
                webSearch = {
                  enable = lib.mkEnableOption "webSearch";
                  mcp.enable = lib.mkOption {
                    type = lib.types.bool;
                    default = true;
                  };
                };
                uxUiSkills.enable = lib.mkEnableOption "uxUiSkills";
              };
              assertions = lib.mkOption {
                type = lib.types.listOf lib.types.attrs;
                default = [];
              };
            };
            config.badwater.ai.pi = piCfg;
          }
        ];
      }).config;
    p = c.badwater.ai.pi;
  in {
    pkgs = map (x: x.name) p.packages;
    remoteOut = (lib.findFirst (x: x.name == "remote-pi") {package.outPath = null;} p.packages).package.outPath;
    vim = p.vim.modal.enable;
    commitRules = p.settings.commitRules;
    graphify = p.graphify.enable;
    graphifyMcp = p.graphify.mcp.enable;
    webSearch = p.webSearch.enable;
    webSearchMcp = p.webSearch.mcp.enable;
    uxUi = p.uxUiSkills.enable;
    valid = lib.all (a: a.assertion) c.assertions;
  };

  # 1. Disabled categories must stay completely lazy (never evaluate pkgs.piPackages).
  disabled = run (throw "disabled categories forced pkgs.piPackages") {};

  # 2. Legacy standalone webSearch.enable = true keeps MCP enabled by default.
  legacyWeb = run (throw "legacy webSearch forced piPackages") {
    enable = true;
    webSearch.enable = true;
  };

  # 3. all = true enables defaults per category without turning on opt-in-only items.
  allDefaults = run fullRegistry {
    enable = true;
    categories = {
      ui.all = true;
      dev.all = true;
      session.all = true;
      workflow.all = true;
      design.all = true;
      creative.all = true;
    };
  };

  # 4. Individual enable = false overrides all = true; package override works; MCP opt-in works.
  overridden = run fullRegistry {
    enable = true;
    categories = {
      ui = {
        all = true;
        hunkReview.enable = false;
        vim.enable = true;
      };
      dev = {
        all = true;
        chromeDevtools.enable = false;
        graphify.mcp.enable = true;
        webSearch.mcp.enable = true;
      };
      session = {
        all = true;
        remotePi.package = customRemote;
        changelog.enable = true;
        createHandoff.enable = true;
      };
      design = {
        appleDesign.enable = true;
        uxUiSkills.enable = true;
      };
    };
  };

  # 5. Negative controls: disabled Pi, missing platform package, TUI conflict, /btw conflict.
  noPi = run fullRegistry {categories.ui.all = true;};
  missingPkg = run (mkRegistry ["pi-open-tui" "hunk-review"]) {
    enable = true;
    categories.creative.raea.enable = true;
  };
  tuiConflict = run fullRegistry {
    enable = true;
    categories.ui = {
      all = true;
      archimedes.enable = true;
    };
  };
  btwConflict = run fullRegistry {
    enable = true;
    categories.session = {
      all = true;
      rpivBtw.enable = true;
    };
  };
  swapTui = run fullRegistry {
    enable = true;
    categories.ui = {
      all = true;
      openTui.enable = false;
      archimedes.enable = true;
    };
  };
in
  assert disabled.valid && disabled.pkgs == [] && !disabled.commitRules && !disabled.webSearch;
  assert legacyWeb.valid && legacyWeb.webSearch && legacyWeb.webSearchMcp;
  assert allDefaults.valid;
  assert allDefaults.commitRules && allDefaults.graphify && !allDefaults.graphifyMcp;
  assert allDefaults.webSearch && !allDefaults.webSearchMcp;
  assert !allDefaults.vim && !allDefaults.uxUi;
  assert builtins.elem "pi-open-tui" allDefaults.pkgs && !(builtins.elem "pi-archimedes" allDefaults.pkgs);
  assert builtins.elem "pi-btw" allDefaults.pkgs && !(builtins.elem "rpiv-btw" allDefaults.pkgs);
  assert builtins.elem "rpiv-todo" allDefaults.pkgs && builtins.elem "rpiv-ask-user-question" allDefaults.pkgs;
  assert !(builtins.elem "rpiv-skill-changelog" allDefaults.pkgs) && !(builtins.elem "rpiv-skill-create-handoff" allDefaults.pkgs);
  assert builtins.elem "charles-skills" allDefaults.pkgs && builtins.elem "raea" allDefaults.pkgs;
  assert builtins.length allDefaults.pkgs == 24;
  assert overridden.valid;
  assert !(builtins.elem "hunk-review" overridden.pkgs) && !(builtins.elem "pi-chrome-devtools" overridden.pkgs);
  assert overridden.vim && overridden.graphifyMcp && overridden.webSearchMcp && overridden.uxUi;
  assert overridden.remoteOut == customRemote.outPath;
  assert builtins.elem "rpiv-skill-changelog" overridden.pkgs && builtins.elem "rpiv-skill-create-handoff" overridden.pkgs;
  assert builtins.elem "apple-design" overridden.pkgs && !(builtins.elem "taste-skill" overridden.pkgs);
  assert !noPi.valid;
  assert !missingPkg.valid;
  assert !tuiConflict.valid;
  assert !btwConflict.valid;
  assert swapTui.valid && builtins.elem "pi-archimedes" swapTui.pkgs && !(builtins.elem "pi-open-tui" swapTui.pkgs); true
