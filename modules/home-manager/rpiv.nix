{
  config,
  lib,
  pkgs,
  ...
}: let
  pi = config.badwater.ai.pi;
  cfg = pi.rpiv;
  plugins = ["todo" "ask-user-question" "btw"];
  skills = ["changelog" "create-handoff"];
  switches = kind: names: lib.genAttrs names (name: {enable = lib.mkEnableOption "the standalone RPIV ${kind} ${name}";});
  selected =
    map (name: "rpiv-${name}") (builtins.filter (name: cfg.${name}.enable) plugins)
    ++ map (name: "rpiv-skill-${name}") (builtins.filter (name: cfg.skills.${name}.enable) skills);
  registry = pkgs.piPackages or {};
in {
  options.badwater.ai.pi.rpiv = switches "plugin" plugins // {skills = switches "skill" skills;};
  config = lib.mkIf (selected != []) {
    assertions = [
      {
        assertion = pi.enable;
        message = "RPIV selections require badwater.ai.pi.enable.";
      }
      {
        assertion = lib.all (name: builtins.hasAttr name registry) selected;
        message = "Selected RPIV components require their corresponding pi-nix packages.";
      }
      {
        assertion = !cfg.btw.enable || !(builtins.any (p: p.name == "pi-btw") pi.packages);
        message = "Choose one /btw owner: pi-btw or badwater.ai.pi.rpiv.btw.enable, not both.";
      }
    ];
    badwater.ai.pi.packages = lib.mkAfter (map (name: registry.${name}) (builtins.filter (name: builtins.hasAttr name registry) selected));
  };
}
