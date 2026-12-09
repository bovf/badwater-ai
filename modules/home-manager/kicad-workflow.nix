{
  config,
  lib,
  pkgs,
  ...
}: let
  ai = config.badwater.ai;
  cfg = ai.kicadWorkflow;
  clients = ["pi" "opencode"];
  anyClient = pred: lib.any (name: pred cfg.agents.${name}) clients;
  native = pkgs.stdenv.hostPlatform.system == "x86_64-linux";
  skills = pkgs.kicad-pcb-workflow-skills or null;
  hasSkills =
    skills
    != null
    && skills ? skillNames
    && builtins.isList skills.skillNames
    && skills.skillNames != []
    && lib.all (name: builtins.isString name && builtins.match "[a-z0-9][a-z0-9-]*" name != null) skills.skillNames;
  runtimeReady = cfg.runtime.enable && native && cfg.kicadPackage != null && pkgs ? kicad-pcb-workflow;
  cli = pkgs.kicad-pcb-workflow.override {
    kicad = cfg.kicadPackage;
    withFreerouting = cfg.freerouting.enable;
  };
  mcp = pkgs.kicad-pcb-mcp.override {kicad = cfg.kicadPackage;};

  # Treat a project as an argument, never a Nix path or input to be copied into
  # the store. The producer's launcher checks the actual directory at runtime.
  validDir = dir:
    dir
    != null
    && !builtins.hasContext dir
    && builtins.match "/[^[:cntrl:]]+" dir != null
    && lib.all (s: !(builtins.elem s ["" "." ".."])) (lib.splitString "/" (lib.removePrefix "/" dir))
    && !lib.any (root: dir == root || lib.hasPrefix "${root}/" dir) ["/nix" "/proc" "/dev" "/sys" "/state" "/bin"]
    && !(builtins.elem dir ["/home" "/root" "/tmp" config.home.homeDirectory])
    && !(lib.hasPrefix "${dir}/" config.home.homeDirectory);
  readonly = name: cfg.agents.${name}.mcp.mode == "readonly";
  connect = name: readonly name && cfg.agents.${name}.enable && ai.${name}.enable && runtimeReady && pkgs ? kicad-pcb-mcp && validDir cfg.agents.${name}.mcp.projectDir;
  args = name: ["--project" cfg.agents.${name}.mcp.projectDir];
in {
  options.badwater.ai.kicadWorkflow = {
    runtime.enable = lib.mkEnableOption "the local pcb-workflow CLI (independent of the GUI and agent skills)";
    kicadPackage = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default =
        if cfg.runtime.enable && native && pkgs ? kicad
        then pkgs.kicad.override {with3d = false;}
        else null;
      defaultText = lib.literalExpression "pkgs.kicad.override { with3d = false; } when the native runtime is enabled, otherwise null";
      description = "KiCad providing both the CLI and matching pcbnew bindings. Add the same package to home.packages separately to expose the desktop app.";
    };
    freerouting.enable = lib.mkEnableOption "the producer's packaged Freerouting/JRE variant of the CLI (does not enable MCP writes)";
    agents = lib.genAttrs clients (name: {
      enable = lib.mkEnableOption "the eight KiCad workflow skills for the already-enabled ${name} client";
      mcp.mode = lib.mkOption {
        type = lib.types.enum ["off" "readonly"];
        default = "off";
        description = "Off declares no server. Readonly registers the isolated stdio launcher for this client, never its HTTP bridge.";
      };
      mcp.projectDir = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Explicit absolute dedicated project directory, as a plain string. Required for readonly mode. Never inferred from HOME or cwd, read at evaluation, or created on activation.";
      };
    });
  };
  config = lib.mkMerge [
    {
      assertions =
        [
          {
            assertion = !cfg.runtime.enable || runtimeReady;
            message = "KiCad workflow runtime requires x86_64-linux, a KiCad package and the kicad-pcb-workflow-nix overlay.";
          }
          {
            assertion = !cfg.freerouting.enable || cfg.runtime.enable;
            message = "KiCad Freerouting requires kicadWorkflow.runtime.enable.";
          }
          {
            assertion = !(anyClient (a: a.enable)) || hasSkills;
            message = "KiCad agent integration requires the producer's kicad-pcb-workflow-skills package.";
          }
        ]
        ++ lib.concatMap (name: [
          {
            assertion = !cfg.agents.${name}.enable || ai.${name}.enable;
            message = "KiCad ${name} skills require badwater.ai.${name}.enable.";
          }
          {
            assertion = !(readonly name) || connect name;
            message = "KiCad ${name} readonly MCP requires the enabled client/skills, native runtime and MCP package, and an absolute dedicated mcp.projectDir string.";
          }
        ])
        clients;
    }
    (lib.mkIf runtimeReady {home.packages = [cli];})
    (lib.mkIf (cfg.agents.pi.enable && ai.pi.enable && hasSkills) {
      badwater.ai.pi.packages = lib.mkAfter [
        {
          name = "kicad-pcb-workflow-skills";
          package = skills;
        }
      ];
    })
    (lib.mkIf (cfg.agents.opencode.enable && ai.opencode.enable && hasSkills) {
      # Add individual XDG links; do not take over OpenCode's skills directory
      # or replace pre-existing settings/skill roots (including Graphify).
      xdg.configFile = lib.listToAttrs (map (name: lib.nameValuePair "opencode/skills/${name}" {source = "${skills}/skills/${name}";}) skills.skillNames);
    })
    (lib.mkIf (connect "pi") {
      badwater.ai.pi.mcpServers.kicad = {
        command = "${mcp}/bin/kicad-mcp";
        args = args "pi";
        exposure = "codemode";
      };
    })
    (lib.mkIf (connect "opencode") {
      programs.opencode.settings.mcp.kicad = {
        type = "local";
        command = ["${mcp}/bin/kicad-mcp"] ++ args "opencode";
        enabled = true;
      };
    })
  ];
}
