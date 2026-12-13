# Evaluation and skill-composition tests for badwater.ai.obscura.
{pkgs}: let
  inherit (pkgs) lib;
  schema = import ../modules/home-manager/pi-mcp-schema.nix {inherit lib;};

  fakeSrc = pkgs.runCommand "fake-obscura-src" {} ''
    mkdir -p "$out/skills/obscura"
    cat > "$out/skills/obscura/SKILL.md" <<'EOF'
    ---
    name: obscura
    description: Test Obscura skill
    ---

    # Obscura
    Upstream body.
    EOF
  '';

  fakeObscura = {
    type = "derivation";
    name = "obscura-0.2.2";
    version = "0.2.2";
    outPath = "/nix/store/00000000000000000000000000000000-obscura-0.2.2";
    src = fakeSrc;
  };

  run = {
    obscuraPkg ? fakeObscura,
    piEnable ? false,
    agyEnable ? false,
    cfg ? {},
    piCfg ? {},
    agyCfg ? {},
  }: let
    c =
      (lib.evalModules {
        specialArgs.pkgs =
          pkgs
          // {
            obscura = obscuraPkg;
          };
        modules = [
          ../modules/home-manager/obscura.nix
          {
            options = {
              badwater.ai.pi.enable = lib.mkEnableOption "pi";
              badwater.ai.pi.mcpServers = lib.mkOption {
                type = lib.types.attrsOf lib.types.attrs;
                default = {};
              };
              badwater.ai.agyCli.enable = lib.mkEnableOption "agyCli";
              home.file = lib.mkOption {
                type = lib.types.attrsOf lib.types.attrs;
                default = {};
              };
              home.packages = lib.mkOption {
                type = lib.types.listOf lib.types.attrs;
                default = [];
              };
              assertions = lib.mkOption {
                type = lib.types.listOf lib.types.attrs;
                default = [];
              };
            };
            config.badwater.ai = {
              obscura = cfg;
              pi = {
                enable = piEnable;
                obscura = piCfg;
              };
              agyCli = {
                enable = agyEnable;
                skills.obscura = agyCfg;
              };
            };
          }
        ];
      }).config;
  in {
    fileNames = builtins.attrNames c.home.file;
    files = c.home.file;
    pkgNames = map (p: p.name) c.home.packages;
    mcp = c.badwater.ai.pi.mcpServers;
    valid = lib.all (a: a.assertion) c.assertions;
  };

  # 1. Disabled stays empty and valid.
  disabled = run {};

  # 2. CLI only.
  cliOnly = run {
    cfg.enable = true;
  };

  # 3. CLI + Pi skill + AGY skill, MCP off by default.
  skillsOnly = run {
    piEnable = true;
    agyEnable = true;
    cfg.enable = true;
    piCfg.enable = true;
    agyCfg.enable = true;
  };

  # 4. Opt-in MCP with stealth enabled.
  withMcp = run {
    piEnable = true;
    cfg.enable = true;
    piCfg = {
      enable = true;
      mcp = {
        enable = true;
        stealth = true;
        exposure = "codemode";
      };
    };
  };

  # 5. Negative controls.
  piSkillWithoutObscura = run {
    piEnable = true;
    piCfg.enable = true;
  };
  piMcpWithoutPi = run {
    cfg.enable = true;
    piCfg.mcp.enable = true;
  };
  agySkillWithoutAgy = run {
    cfg.enable = true;
    agyCfg.enable = true;
  };
  missingPkg = run {
    obscuraPkg = null;
    cfg.enable = true;
  };

  # Also verify real nixpkgs pkgs.obscura exposes skills/obscura/SKILL.md.
  realSkill =
    (run {
      obscuraPkg = pkgs.obscura;
      piEnable = true;
      cfg.enable = true;
      piCfg.enable = true;
    }).files.".pi/agent/skills/obscura/SKILL.md".source;
in
  assert disabled.valid && disabled.fileNames == [] && disabled.pkgNames == [] && disabled.mcp == {};
  assert cliOnly.valid && cliOnly.fileNames == [] && cliOnly.pkgNames == ["obscura-0.2.2"] && cliOnly.mcp == {};
  assert skillsOnly.valid
  && lib.sort builtins.lessThan skillsOnly.fileNames
  == [
    ".gemini/config/skills/obscura/SKILL.md"
    ".pi/agent/skills/obscura/SKILL.md"
  ]
  && skillsOnly.mcp == {};
  assert withMcp.valid
  && withMcp.mcp ? obscura
  && schema withMcp.mcp.obscura
  && withMcp.mcp.obscura.command == "${fakeObscura}/bin/obscura"
  && withMcp.mcp.obscura.args == ["mcp" "--stealth"]
  && withMcp.mcp.obscura.exposure == "codemode";
  assert !piSkillWithoutObscura.valid;
  assert !piMcpWithoutPi.valid;
  assert !agySkillWithoutAgy.valid;
  assert !missingPkg.valid;
    pkgs.runCommand "obscura-home-options" {} ''
      test -s ${skillsOnly.files.".pi/agent/skills/obscura/SKILL.md".source}
      head -n 1 ${skillsOnly.files.".pi/agent/skills/obscura/SKILL.md".source} | grep -qx -- '---'
      grep -q "System context (added by the badwater-ai Home Manager module)" ${skillsOnly.files.".pi/agent/skills/obscura/SKILL.md".source}
      grep -q "Upstream body." ${skillsOnly.files.".pi/agent/skills/obscura/SKILL.md".source}
      test -s ${realSkill}
      head -n 1 ${realSkill} | grep -qx -- '---'
      grep -q "name: obscura" ${realSkill}
      grep -q "System context (added by the badwater-ai Home Manager module)" ${realSkill}
      touch "$out"
    ''
