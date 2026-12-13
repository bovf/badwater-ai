{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.badwater.ai.obscura;
  piCfg = config.badwater.ai.pi.obscura;
  agyCfg = config.badwater.ai.agyCli.skills.obscura;
  needsSkill = piCfg.enable || agyCfg.enable;

  obscuraSkillPreamble = pkgs.writeText "obscura-skill-preamble.md" ''
    # System context (added by the badwater-ai Home Manager module)

    - package: `obscura` ${cfg.package.version or "unknown"} (installed via Nixpkgs with `render` and `stealth` features enabled)
    - binary: `${cfg.package}/bin/obscura` (already on `PATH` as `obscura`)

    Do **not** run `cargo build`, download release archives, or run Docker to obtain `obscura` — invoke `obscura` directly from `PATH` (for example `obscura --stealth fetch https://example.com --dump text`).

    ---
  '';

  obscuraSkill = pkgs.runCommand "obscura-skill.md" {} ''
    upstream=${cfg.package.src}/skills/obscura/SKILL.md
    second=$(grep -n '^---$' "$upstream" | sed -n '2p' | cut -d: -f1)
    if [ -z "$second" ]; then
      cat ${obscuraSkillPreamble} "$upstream" > "$out"
    else
      head -n "$second" "$upstream" > "$out"
      printf '\n' >> "$out"
      cat ${obscuraSkillPreamble} >> "$out"
      printf '\n' >> "$out"
      tail -n "+$((second + 1))" "$upstream" >> "$out"
    fi
  '';
in {
  options.badwater.ai = {
    obscura = {
      enable = lib.mkEnableOption "Obscura lightweight headless Rust/V8 browser (render + stealth)";

      package = lib.mkOption {
        type = lib.types.nullOr lib.types.package;
        default = pkgs.obscura or null;
        description = "Obscura package. Defaults to pkgs.obscura from nixpkgs.";
      };
    };

    pi.obscura = {
      enable = lib.mkEnableOption "register Obscura as a Pi skill";

      mcp = {
        enable = lib.mkEnableOption "register Obscura's built-in stdio MCP server in ~/.pi/agent/mcp.json (opt-in)";

        stealth = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Pass --stealth when launching `obscura mcp`.";
        };

        exposure = lib.mkOption {
          type = lib.types.enum ["codemode" "deferred" "direct" "hidden"];
          default = "deferred";
          description = "Pi built-in MCP tool exposure mode for the Obscura server.";
        };
      };
    };

    agyCli.skills.obscura = {
      enable = lib.mkEnableOption "Obscura browser automation skill for Antigravity CLI";
    };
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = !cfg.enable || cfg.package != null;
          message = "badwater.ai.obscura.enable requires badwater.ai.obscura.package (or pkgs.obscura) to be set.";
        }
        {
          assertion = !piCfg.enable || (config.badwater.ai.pi.enable && cfg.enable);
          message = "badwater.ai.pi.obscura.enable requires badwater.ai.pi.enable and badwater.ai.obscura.enable.";
        }
        {
          assertion = !piCfg.mcp.enable || (config.badwater.ai.pi.enable && cfg.enable);
          message = "badwater.ai.pi.obscura.mcp.enable requires badwater.ai.pi.enable and badwater.ai.obscura.enable.";
        }
        {
          assertion = !agyCfg.enable || (config.badwater.ai.agyCli.enable && cfg.enable);
          message = "badwater.ai.agyCli.skills.obscura.enable requires badwater.ai.agyCli.enable and badwater.ai.obscura.enable.";
        }
        {
          assertion = !needsSkill || (cfg.package != null && cfg.package ? src);
          message = "Obscura skills require badwater.ai.obscura.package to expose a .src attribute containing skills/obscura/SKILL.md.";
        }
      ];
    }

    (lib.mkIf cfg.enable {
      home.packages = [cfg.package];
    })

    (lib.mkIf (cfg.enable && config.badwater.ai.pi.enable && piCfg.enable) {
      home.file.".pi/agent/skills/obscura/SKILL.md".source = obscuraSkill;
    })

    (lib.mkIf (cfg.enable && config.badwater.ai.pi.enable && piCfg.mcp.enable) {
      badwater.ai.pi.mcpServers.obscura = {
        type = "stdio";
        command = "${cfg.package}/bin/obscura";
        args = ["mcp"] ++ lib.optional piCfg.mcp.stealth "--stealth";
        exposure = piCfg.mcp.exposure;
        description = "Lightweight headless Rust/V8 browser (Obscura) for navigation, snapshots, JS eval, screenshots, and web extraction.";
      };
    })

    (lib.mkIf (cfg.enable && config.badwater.ai.agyCli.enable && agyCfg.enable) {
      home.file.".gemini/config/skills/obscura/SKILL.md".source = obscuraSkill;
    })
  ];
}
