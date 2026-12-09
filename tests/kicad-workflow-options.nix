# Small option matrix. The consumer additionally checks the actual producer and both HM entry points.
{pkgs}: let
  inherit (pkgs) lib;
  pkg = name: pkgs.runCommand name {} ''mkdir "$out"'';
  lean = pkg "fixture-kicad-lean";
  full = pkg "fixture-kicad-full";
  skills = (pkg "fixture-pcb-skills") // {skillNames = ["kicad-mcp" "pcb-verify"];};
  native = {
    stdenv.hostPlatform.system = "x86_64-linux";
    kicad.override = {with3d}:
      if with3d
      then full
      else lean;
    kicad-pcb-workflow-skills = skills;
    kicad-pcb-workflow.override = {
      kicad,
      withFreerouting,
    }:
      (pkg "fixture-pcb-cli") // {inherit kicad withFreerouting;};
    kicad-pcb-mcp.override = {kicad}:
      if kicad == full
      then pkg "fixture-full-mcp"
      else pkg "fixture-lean-mcp";
  };
  unavailable = throw "a disabled KiCad dependency was forced";
  noRuntime =
    native
    // {
      kicad = unavailable;
      kicad-pcb-workflow = unavailable;
      kicad-pcb-mcp = unavailable;
    };
  run = packages: settings: let
    c =
      (lib.evalModules {
        specialArgs.pkgs = packages;
        modules = [
          ../modules/home-manager/kicad-workflow.nix
          {
            options = {
              badwater.ai.pi.enable = lib.mkEnableOption "Pi";
              badwater.ai.pi.packages = lib.mkOption {
                type = lib.types.listOf lib.types.attrs;
                default = [];
              };
              badwater.ai.pi.mcpServers = lib.mkOption {
                type = lib.types.attrsOf lib.types.attrs;
                default = {};
              };
              badwater.ai.opencode.enable = lib.mkEnableOption "OpenCode";
              programs.opencode.settings = lib.mkOption {
                type = lib.types.attrs;
                default = {};
              };
              xdg.configFile = lib.mkOption {
                type = lib.types.attrsOf lib.types.attrs;
                default = {};
              };
              home.homeDirectory = lib.mkOption {
                type = lib.types.str;
                default = "/home/fixture";
              };
              home.packages = lib.mkOption {
                type = lib.types.listOf lib.types.package;
                default = [];
              };
              assertions = lib.mkOption {
                type = lib.types.listOf lib.types.attrs;
                default = [];
              };
            };
            config.badwater.ai = settings;
          }
        ];
      }).config;
  in {
    valid = lib.all (a: a.assertion) c.assertions;
    cli = c.home.packages;
    pi = map (p: p.name) c.badwater.ai.pi.packages;
    files = lib.mapAttrs (_: v: toString v.source) c.xdg.configFile;
    pm = c.badwater.ai.pi.mcpServers;
    om = c.programs.opencode.settings.mcp or {};
  };
  clients = {
    pi.enable = true;
    opencode.enable = true;
  };
  selected = {agents = clients;};
  test = p: cfg: run p (clients // {kicadWorkflow = cfg;});
  off = {
    valid = true;
    cli = [];
    pi = [];
    files = {};
    pm = {};
    om = {};
  };
  dataOnly = test (noRuntime // {stdenv.hostPlatform.system = "aarch64-darwin";}) selected;
  cliOnly = test native {runtime.enable = true;};
  routed = test native {
    runtime.enable = true;
    kicadPackage = full;
    freerouting.enable = true;
  };
  dir = "/home/fixture/CAD/test carrier";
  review = {
    runtime.enable = true;
    kicadPackage = full;
    agents.pi = {
      enable = true;
      mcp = {
        mode = "readonly";
        projectDir = dir;
      };
    };
  };
  both = test native (lib.recursiveUpdate review {
    agents.opencode = {
      enable = true;
      mcp = {
        mode = "readonly";
        projectDir = "/tmp/other board";
      };
    };
  });
  cmd = "${pkg "fixture-full-mcp"}/bin/kicad-mcp";
in
  assert test (noRuntime // {kicad-pcb-workflow-skills = unavailable;}) {} == off;
  assert dataOnly
  == off
  // {
    pi = ["kicad-pcb-workflow-skills"];
    files = lib.listToAttrs (map (s: lib.nameValuePair "opencode/skills/${s}" "${skills}/skills/${s}") skills.skillNames);
  };
  assert cliOnly.valid && (builtins.head cliOnly.cli).kicad == lean && !(builtins.head cliOnly.cli).withFreerouting && cliOnly.pi == [] && cliOnly.files == {} && cliOnly.pm == {} && cliOnly.om == {};
  assert routed.valid && (builtins.head routed.cli).kicad == full && (builtins.head routed.cli).withFreerouting;
  assert (test native review).om == {};
  assert both.valid
  && both.pm.kicad
  == {
    command = cmd;
    args = ["--project" dir];
    exposure = "codemode";
  };
  assert both.om.kicad
  == {
    type = "local";
    command = [cmd "--project" "/tmp/other board"];
    enabled = true;
  };
  assert !(test native {freerouting.enable = true;}).valid;
  assert !(run native {kicadWorkflow = selected;}).valid;
  assert !(test (removeAttrs native ["kicad-pcb-workflow-skills"]) selected).valid;
  assert !(test (native // {kicad-pcb-workflow-skills = skills // {skillNames = "invalid";};}) selected).valid;
  assert !(test (removeAttrs native ["kicad-pcb-mcp"]) review).valid;
  assert !(test (noRuntime // {stdenv.hostPlatform.system = "aarch64-darwin";}) {runtime.enable = true;}).valid;
  assert !(test native (lib.recursiveUpdate review {runtime.enable = false;})).valid;
  assert !(test native (lib.recursiveUpdate review {agents.pi.enable = false;})).valid;
  assert lib.all (path: !(test native (lib.recursiveUpdate review {agents.pi.mcp.projectDir = path;})).valid)
  [null "relative" "/" "/tmp" "/home/fixture" "/home/fixture/../other" "/nix/store/item" "${lean}"]; true
