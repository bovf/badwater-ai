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
                settings.commitRules = lib.mkEnableOption "commitRules";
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
                screenshot.enable = lib.mkEnableOption "screenshot";
                craftAnything.enable = lib.mkEnableOption "craftAnything";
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
    screenshot = p.screenshot.enable;
    craftAnything = p.craftAnything.enable;
    valid = lib.all (a: a.assertion) c.assertions;
  };

  # 1. Disabled categories stay completely lazy (never touch pkgs.piPackages).
  disabled = run (throw "disabled categories forced pkgs.piPackages") {};

  # 2. Legacy standalone webSearch.enable = true keeps MCP enabled by default.
  legacyWeb = run (throw "legacy webSearch forced piPackages") {
    enable = true;
    webSearch.enable = true;
  };

  # 3. Every active category all = true enables 100% of that category; unused stays off.
  allActive = run fullRegistry {
    enable = true;
    categories = {
      ui.all = true;
      dev.all = true;
      session.all = true;
      workflow.all = true;
      frontend.all = true;
      creative.all = true;
    };
  };

  # 4. Individual enable = false overrides all = true; unused items opt in individually; package override works.
  overridden = run fullRegistry {
    enable = true;
    categories = {
      ui = {
        all = true;
        hunkReview.enable = false;
      };
      dev = {
        all = true;
        webSearch.mcp.enable = true;
      };
      session = {
        all = true;
        remotePi.package = customRemote;
      };
      unused = {
        appleDesign.enable = true;
        uxUiSkills.enable = true;
        screenshot.enable = true;
        craftAnything.enable = true;
        changelog.enable = true;
        vim.enable = true;
      };
    };
  };

  # 5. Negative controls & swap.
  noPi = run fullRegistry {categories.ui.all = true;};
  missingPkg = run (mkRegistry ["pi-open-tui" "hunk-review"]) {
    enable = true;
    categories.unused.raea.enable = true;
  };
  tuiConflict = run fullRegistry {
    enable = true;
    categories = {
      ui.all = true;
      unused.archimedes.enable = true;
    };
  };
  btwConflict = run fullRegistry {
    enable = true;
    categories = {
      session.all = true;
      unused.rpivBtw.enable = true;
    };
  };
  swapTui = run fullRegistry {
    enable = true;
    categories = {
      ui = {
        all = true;
        openTui.enable = false;
      };
      unused.archimedes.enable = true;
    };
  };
in
  assert disabled.valid && disabled.pkgs == [] && !disabled.commitRules && !disabled.webSearch;
  assert legacyWeb.valid && legacyWeb.webSearch && legacyWeb.webSearchMcp;
  assert allActive.valid;
  assert allActive.commitRules && allActive.graphify && !allActive.graphifyMcp;
  assert allActive.webSearch && !allActive.webSearchMcp;
  assert !allActive.vim && !allActive.uxUi && !allActive.screenshot && !allActive.craftAnything;
  assert allActive.pkgs
  == [
    "hunk-review"
    "pi-open-tui"
    "pi-subagents"
    "remote-pi"
    "pi-wait-what"
    "pi-btw"
    "pi-goal"
    "pi-lsp"
    "ponytail"
    "i-have-adhd"
    "unslop-anything"
    "anti-slop"
    "humanlayer-skills"
    "pi-chrome-devtools"
    "pixelcore"
    "charles-skills"
    "rpiv-todo"
    "rpiv-ask-user-question"
  ];
  assert overridden.valid;
  assert !(builtins.elem "hunk-review" overridden.pkgs);
  assert overridden.webSearchMcp && !overridden.graphifyMcp;
  assert overridden.vim && overridden.uxUi && overridden.screenshot && overridden.craftAnything;
  assert overridden.remoteOut == customRemote.outPath;
  assert builtins.elem "apple-design" overridden.pkgs && builtins.elem "rpiv-skill-changelog" overridden.pkgs;
  assert !(builtins.elem "taste-skill" overridden.pkgs) && !(builtins.elem "cook" overridden.pkgs);
  assert !noPi.valid;
  assert !missingPkg.valid;
  assert !tuiConflict.valid;
  assert !btwConflict.valid;
  assert swapTui.valid && builtins.elem "pi-archimedes" swapTui.pkgs && !(builtins.elem "pi-open-tui" swapTui.pkgs); true
