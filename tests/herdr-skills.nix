{pkgs}: let
  inherit (pkgs) lib;
  clients = ["pi" "opencode" "claudeCode" "agyCli"];
  enabled = lib.genAttrs clients (_: {enable = true;});
  optIn = client: {${client}.herdr.enable = true;};
  run = packages: settings: let
    files = lib.mkOption {
      type = lib.types.attrsOf lib.types.attrs;
      default = {};
    };
    c =
      (lib.evalModules {
        specialArgs.pkgs = packages;
        modules = [
          ../modules/home-manager/herdr-skills.nix
          {
            options = {
              badwater.ai = lib.genAttrs clients (name: {enable = lib.mkEnableOption name;});
              home.file = files;
              xdg.configFile = files;
            };
            config.badwater.ai = settings;
          }
        ];
      }).config;
  in {
    home = lib.mapAttrs (_: v: v.source) c.home.file;
    xdg = lib.mapAttrs (_: v: v.source) c.xdg.configFile;
  };
  off = {
    home = {};
    xdg = {};
  };
  lazy = throw "Disabled Herdr skills forced their packages";
  selected = client: run pkgs (lib.recursiveUpdate enabled (optIn client));
  pi = (selected "pi").home;
  mux = pi.".pi/agent/skills/herdr/SKILL.md";
  core = pi.".pi/agent/skills/herdr-core/SKILL.md";
  pair = root: {
    "${root}/herdr/SKILL.md" = mux;
    "${root}/herdr-core/SKILL.md" = core;
  };
in
  assert run lazy enabled == off;
  assert lib.all (client: run lazy (optIn client) == off) clients;
  assert selected "pi" == off // {home = pair ".pi/agent/skills";};
  assert selected "opencode" == off // {xdg = pair "opencode/skills";};
  assert selected "claudeCode" == off // {home = pair ".claude/skills";};
  assert selected "hermes" == off // {home = pair ".hermes/skills";};
  assert selected "agyCli" == off // {home = pair ".gemini/antigravity-cli/skills";};
    pkgs.runCommand "herdr-skills" {} ''
      check() {
        grep -Fxq "name: $1" "$2"
        grep -Fxq 'disable-model-invocation: true' "$2"
        # Only the four-line upstream header is replaced, not the guide itself.
        tail -n +5 "$3/share/skills/$1/$1/SKILL.md" | cmp - <(tail -n +7 "$2")
      }
      check herdr ${mux} ${pkgs.herdr}
      check herdr-core ${core} ${pkgs.herdr-core}
      touch "$out"
    ''
