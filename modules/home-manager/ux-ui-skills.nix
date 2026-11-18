{
  config,
  lib,
  pkgs,
  ...
}: let
  pi = config.badwater.ai.pi;
  cfg = pi.uxUiSkills;
  linux = pkgs.stdenv.hostPlatform.isLinux;
  valid =
    cfg.package
    != null
    && cfg.package ? cliPackage
    && lib.isDerivation cfg.package.cliPackage
    && cfg.package ? skillNames
    && builtins.isList cfg.package.skillNames
    && builtins.all builtins.isString cfg.package.skillNames;
in {
  options.badwater.ai.pi.uxUiSkills = {
    enable = lib.mkEnableOption "23 portable, Nix-managed UX/UI Pi skills and their scoped QA kit (not hooks, MCP or target permission)";
    package = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default =
        if cfg.enable && linux
        then pkgs.ux-ui-agent-skills or null
        else null;
      description = "Producer skill package with cliPackage/skillNames metadata; disabled configurations do not evaluate it.";
    };
  };
  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = !cfg.enable || pi.enable;
          message = "badwater.ai.pi.uxUiSkills.enable requires badwater.ai.pi.enable.";
        }
        {
          assertion = !cfg.enable || linux;
          message = "The managed UX/UI QA runtime currently supports Linux only.";
        }
        {
          assertion = !cfg.enable || (valid && builtins.length (lib.unique cfg.package.skillNames) == 23 && builtins.all (lib.hasPrefix "ux-ui-") cfg.package.skillNames);
          message = "UX/UI skills require the reviewed producer package with cliPackage and 23 ux-ui-prefixed skillNames.";
        }
      ];
    }
    (lib.mkIf cfg.enable {
      badwater.ai.pi.packages = lib.mkAfter (lib.optional valid {
        name = "ux-ui-agent-skills";
        package = cfg.package;
      });
      home.packages = lib.optional valid cfg.package.cliPackage;
    })
  ];
}
