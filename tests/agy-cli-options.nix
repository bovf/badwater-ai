# Pure module evaluation tests for badwater.ai.agyCli skills and commitRules plugin.
{pkgs}: let
  inherit (pkgs) lib;

  mkPkg = name: extra:
    {
      type = "derivation";
      inherit name;
      outPath = "/nix/store/00000000000000000000000000000000-${name}";
    }
    // extra;

  fakeCli = mkPkg "badwater-cli" {};
  fakeAgy = mkPkg "antigravity-cli" {
    meta.platforms = [pkgs.stdenv.hostPlatform.system];
    overrideAttrs = _: mkPkg "antigravity-cli-wrapped" {};
  };

  fullRegistry = {
    i-have-adhd.package = mkPkg "i-have-adhd" {};
    ponytail.package = mkPkg "ponytail" {};
  };

  codingPkg = mkPkg "badwater-coding" {
    piHomePackages = [fakeCli];
  };

  customAdhd = mkPkg "custom-i-have-adhd" {};

  run = {
    piPackages ? fullRegistry,
    agyPkg ? fakeAgy,
    cfg ? {},
  }: let
    files = lib.mkOption {
      type = lib.types.attrsOf lib.types.attrs;
      default = {};
    };
    c =
      (lib.evalModules {
        specialArgs.pkgs = {
          inherit (pkgs) lib stdenv makeWrapper;
          inherit piPackages;
          antigravity-cli = agyPkg;
        };
        modules = [
          ../modules/home-manager/agy-cli.nix
          {
            options = {
              home.file = files;
              home.packages = lib.mkOption {
                type = lib.types.listOf lib.types.attrs;
                default = [];
              };
              assertions = lib.mkOption {
                type = lib.types.listOf lib.types.attrs;
                default = [];
              };
            };
            config.badwater.ai.agyCli = cfg;
          }
        ];
      }).config;
  in {
    fileNames = builtins.attrNames c.home.file;
    files = c.home.file;
    pkgNames = map (p: p.name) c.home.packages;
    valid = lib.all (a: a.assertion) c.assertions;
  };

  # 1. Disabled stays completely lazy (never touches pkgs.piPackages or antigravity-cli).
  disabled = run {
    piPackages = throw "disabled agyCli forced piPackages";
    agyPkg = throw "disabled agyCli forced antigravity-cli";
    cfg = {};
  };

  # 2. Bare enable with no skills stays lazy on pkgs.piPackages.
  bare = run {
    piPackages = throw "bare agyCli forced piPackages";
    cfg = {enable = true;};
  };

  # 3. Full selection: iHaveAdhd + ponytail + badwaterCoding + commitRules.
  full = run {
    cfg = {
      enable = true;
      commitRules.enable = true;
      skills = {
        iHaveAdhd.enable = true;
        ponytail.enable = true;
        badwaterCoding = {
          enable = true;
          package = codingPkg;
        };
      };
    };
  };

  # 4. Explicit package override works without touching pkgs.piPackages.
  overridden = run {
    piPackages = throw "override forced piPackages";
    cfg = {
      enable = true;
      skills.iHaveAdhd = {
        enable = true;
        package = customAdhd;
      };
    };
  };

  # 5. Negative controls.
  skillsWithoutAgy = run {
    cfg = {
      commitRules.enable = true;
      skills.ponytail.enable = true;
    };
  };
  missingCodingPkg = run {
    cfg = {
      enable = true;
      skills.badwaterCoding.enable = true;
    };
  };
  missingRegistryEntry = run {
    piPackages = {};
    cfg = {
      enable = true;
      skills.iHaveAdhd.enable = true;
    };
  };

  expectedFiles = lib.sort builtins.lessThan [
    ".gemini/config/plugins/badwater-commit-rules/plugin.json"
    ".gemini/config/plugins/badwater-commit-rules/rules/AGENTS.md"
    ".gemini/config/skills/badwater-coding"
    ".gemini/config/skills/badwater-onboard"
    ".gemini/config/skills/i-have-adhd"
    ".gemini/config/skills/ponytail"
    ".gemini/config/skills/ponytail-audit"
    ".gemini/config/skills/ponytail-debt"
    ".gemini/config/skills/ponytail-gain"
    ".gemini/config/skills/ponytail-help"
    ".gemini/config/skills/ponytail-review"
  ];
  pluginJson = builtins.fromJSON full.files.".gemini/config/plugins/badwater-commit-rules/plugin.json".text;
  rulesText = full.files.".gemini/config/plugins/badwater-commit-rules/rules/AGENTS.md".text;
in
  assert disabled.valid && disabled.fileNames == [] && disabled.pkgNames == [];
  assert bare.valid && bare.fileNames == [] && bare.pkgNames == ["antigravity-cli-wrapped"];
  assert full.valid;
  assert lib.sort builtins.lessThan full.fileNames == expectedFiles;
  assert full.files.".gemini/config/skills/i-have-adhd".source == "${fullRegistry.i-have-adhd.package}/skills/i-have-adhd";
  assert full.files.".gemini/config/skills/ponytail".source == "${fullRegistry.ponytail.package}/skills/ponytail";
  assert full.files.".gemini/config/skills/ponytail-review".source == "${fullRegistry.ponytail.package}/skills/ponytail-review";
  assert full.files.".gemini/config/skills/badwater-coding".source == "${codingPkg}/skills/badwater-coding";
  assert full.files.".gemini/config/skills/badwater-onboard".source == "${codingPkg}/skills/badwater-onboard";
  assert full.pkgNames == ["antigravity-cli-wrapped" "badwater-cli"];
  assert pluginJson == {name = "badwater-commit-rules";};
  assert lib.hasInfix "conventional commit" rulesText && lib.hasInfix "Co-authored-by" rulesText;
  assert overridden.valid && overridden.files.".gemini/config/skills/i-have-adhd".source == "${customAdhd}/skills/i-have-adhd";
  assert !skillsWithoutAgy.valid && skillsWithoutAgy.fileNames == [];
  assert !missingCodingPkg.valid;
  assert !missingRegistryEntry.valid;
    pkgs.runCommand "agy-cli-home-options" {} ''
      touch "$out"
    ''
