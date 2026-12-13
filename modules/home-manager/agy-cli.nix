{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.badwater.ai.agyCli;
  base = pkgs.antigravity-cli or null;
  available = base != null && lib.meta.availableOn pkgs.stdenv.hostPlatform base;
  managed = base.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or []) ++ [pkgs.makeWrapper];
    postFixup =
      (old.postFixup or "")
      + ''
        wrapProgram "$out/bin/agy" --set AGY_CLI_DISABLE_AUTO_UPDATE 1
        mkdir -p "$out/nix-support"
        touch "$out/nix-support/badwater-local-only"
      '';
  });

  mkSkillOption = desc: {
    enable = lib.mkEnableOption desc;
    package = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = null;
      description = "Optional package override for ${desc}. Defaults to the matching pkgs.piPackages entry when enabled.";
    };
  };

  skillSpecs = [
    {
      item = "iHaveAdhd";
      pkg = "i-have-adhd";
      dirs = ["i-have-adhd"];
      desc = "ADHD response-shaping skill (i-have-adhd) from Pi for Antigravity CLI";
    }
    {
      item = "ponytail";
      pkg = "ponytail";
      dirs = [
        "ponytail"
        "ponytail-audit"
        "ponytail-debt"
        "ponytail-gain"
        "ponytail-help"
        "ponytail-review"
      ];
      desc = "Ponytail minimal-change and review skills (6 skills) from Pi for Antigravity CLI";
    }
    {
      item = "badwaterCoding";
      pkg = "badwater-coding";
      dirs = ["badwater-coding" "badwater-onboard"];
      desc = "Badwater Coding portable skills (badwater-coding and badwater-onboard) for Antigravity CLI";
    }
  ];

  enabledSpecs = builtins.filter (s: cfg.skills.${s.item}.enable) skillSpecs;
  anyCustomization = cfg.commitRules.enable || enabledSpecs != [];

  # Evaluate pkgs.piPackages lazily only when an enabled skill needs a registry default.
  needsRegistry = builtins.filter (s: cfg.skills.${s.item}.package == null) enabledSpecs;
  registry =
    if needsRegistry == []
    then {}
    else pkgs.piPackages or {};
  missingSkills = builtins.filter (s: !(builtins.hasAttr s.pkg registry)) needsRegistry;

  resolvedSpecs = map (s: let
    override = cfg.skills.${s.item}.package;
  in
    s
    // {
      resolved =
        if override != null
        then override
        else registry.${s.pkg}.package;
    }) (builtins.filter (s: cfg.skills.${s.item}.package != null || builtins.hasAttr s.pkg registry) enabledSpecs);

  skillFiles = builtins.listToAttrs (lib.concatMap (s:
    map (dir: {
      name = ".gemini/config/skills/${dir}";
      value.source = "${s.resolved}/skills/${dir}";
    })
    s.dirs)
  resolvedSpecs);

  skillHomePackages = lib.concatMap (s: s.resolved.piHomePackages or []) resolvedSpecs;

  commitRulesFiles = lib.optionalAttrs cfg.commitRules.enable {
    ".gemini/config/plugins/badwater-commit-rules/plugin.json".text =
      builtins.toJSON {
        name = "badwater-commit-rules";
      }
      + "\n";
    ".gemini/config/plugins/badwater-commit-rules/rules/AGENTS.md".text = ''
      # Commit rules

      - Use concise conventional commit subjects when creating commits.
      - Keep commit messages to one subject line or at most 1-2 sentences.
      - Do not add Co-authored-by, Signed-off-by, or other co-author/signature trailers.
    '';
  };
in {
  options.badwater.ai.agyCli = {
    enable =
      lib.mkEnableOption "the pinned official Google Antigravity CLI (local-only, no login or automatic updates)";

    commitRules.enable =
      lib.mkEnableOption "global Antigravity CLI commit rules plugin (concise conventional commits, no co-author/signature trailers)";

    skills = builtins.listToAttrs (map (s: {
        name = s.item;
        value = mkSkillOption s.desc;
      })
      skillSpecs);
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = !anyCustomization || cfg.enable;
          message = "badwater.ai.agyCli skills and commitRules require badwater.ai.agyCli.enable = true.";
        }
        {
          assertion = !cfg.enable || missingSkills == [];
          message = "Selected Antigravity CLI skills require an explicit package or a matching pkgs.piPackages entry: ${builtins.concatStringsSep ", " (map (s: s.pkg) missingSkills)}.";
        }
      ];
    }

    (lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = available;
          message = "badwater.ai.agyCli.enable requires nixpkgs' antigravity-cli on a supported platform.";
        }
      ];
      home.packages = lib.optional available managed ++ skillHomePackages;
      home.file = skillFiles // commitRulesFiles;
    })
  ];
}
