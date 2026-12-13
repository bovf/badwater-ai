{
  config,
  lib,
  pkgs,
  ...
}: let
  ai = config.badwater.ai;
  roots = {
    pi = ".pi/agent/skills";
    opencode = "opencode/skills"; # Relative to XDG_CONFIG_HOME.
    claudeCode = ".claude/skills";
    hermes = ".hermes/skills";
    agyCli = ".gemini/antigravity-cli/skills";
  };

  # Keep the packaged guide, but do not advertise hc as the default agent runner.
  skill = name: package: description:
    pkgs.runCommandLocal "${name}-skill.md" {} ''
      src="${package}/share/skills/${name}/${name}/SKILL.md"
      {
        read -r start
        read -r title
        read -r summary
        read -r end
        if [[ "$start" != --- || "$title" != "name: ${name}" || "$summary" != description:* || "$end" != --- ]]; then
          echo "Review changed ${name} skill frontmatter" >&2
          exit 1
        fi
        printf '%s\n' --- "$title" 'description: "${description}"' 'disable-model-invocation: true' ---
        echo 'Use only on explicit request. This guide does not authorize delegation or access to other sessions or machines.'
        cat
      } < "$src" > "$out"
    '';

  mux = config.programs.herdr.package or null;
  skills = {
    herdr =
      skill "herdr" (
        if mux == null
        then pkgs.herdr
        else mux
      )
      "Use only when asked to control Herdr multiplexer panes, tabs or workspaces inside Herdr.";
    herdr-core =
      skill "herdr-core" pkgs.herdr-core
      "Use only when the user explicitly requests Herdr Core (hc) or the Herdr desktop app.";
  };

  # Hermes is installed independently. The other four clients have Badwater switches.
  link = client: root: let
    enabled = ai.${client}.herdr.enable && (client == "hermes" || ai.${client}.enable);
    files = lib.mapAttrs' (name: source: lib.nameValuePair "${root}/${name}/SKILL.md" {inherit source;}) skills;
  in
    lib.mkIf enabled (
      if client == "opencode"
      then {xdg.configFile = files;}
      else {home.file = files;}
    );
in {
  options.badwater.ai =
    lib.mapAttrs (client: _: {
      herdr.enable = lib.mkEnableOption "the packaged herdr and herdr-core skills for ${client} (skills only)";
    })
    roots;

  config = lib.mkMerge (lib.mapAttrsToList link roots);
}
