{
  inputs,
  system ? "x86_64-linux",
}: let
  lib = import (inputs.nixpkgs + "/lib");
  fixtures = final: _: let
    package = name: final.runCommand name {} ''mkdir -p "$out"'';
  in {
    pi-coding-agent = package "pi-fixture";
    ux-ui-agent-skills = (package "ux-ui-skills-fixture").overrideAttrs (_: {
      passthru = {
        cliPackage = package "ux-ui-cli-fixture";
        skillNames = lib.genList (i: "ux-ui-fixture-" + toString i) 23;
      };
    });
  };
  pkgs = import inputs.nixpkgs {
    inherit system;
    overlays = [fixtures];
  };
  hmLib = import (inputs.home-manager + "/modules/lib/stdlib-extended.nix") lib;
  evaluate = extra:
    hmLib.evalModules {
      class = "homeManager";
      specialArgs.modulesPath = toString (inputs.home-manager + "/modules");
      modules =
        (import (inputs.home-manager + "/modules/modules.nix") {
          inherit pkgs;
          lib = hmLib;
        })
        ++ [
          ../modules/home-manager/ai.nix
          {
            options.sops.secrets = lib.mkOption {
              type = lib.types.attrs;
              default = {};
            };
          }
          {
            nixpkgs.overlays = [fixtures];
            home.username = "fixture";
            home.homeDirectory = "/tmp/ui-policy-home";
            home.stateVersion = "25.11";
          }
          extra
        ];
    };
  enabled.badwater.ai.pi = {
    enable = true;
    uxUiSkills.enable = true;
  };
  cases = {
    defaultOff = {};
    baseline.badwater.ai.pi.enable = true;
    enabled = enabled;
    disabledPoison = {
      badwater.ai.pi.enable = true;
      nixpkgs.overlays = lib.mkAfter [(_: _: {ux-ui-agent-skills = throw "disabled UI package forced";})];
    };
    explicitDisabled = {
      imports = [enabled];
      badwater.ai.pi.uxUiSkills.enable = lib.mkForce false;
    };
    missingPackage = {
      imports = [enabled];
      badwater.ai.pi.uxUiSkills.package = null;
    };
    missingMetadata = {
      imports = [enabled];
      badwater.ai.pi.uxUiSkills.package = pkgs.pi-coding-agent;
    };
    badCount = {
      imports = [enabled];
      badwater.ai.pi.uxUiSkills.package = pkgs.ux-ui-agent-skills.overrideAttrs (old: {passthru = old.passthru // {skillNames = [];};});
    };
    badType = {
      imports = [enabled];
      badwater.ai.pi.uxUiSkills.package = pkgs.ux-ui-agent-skills.overrideAttrs (old: {passthru = old.passthru // {skillNames = "invalid";};});
    };
    piOff = {
      imports = [enabled];
      badwater.ai.pi.enable = lib.mkForce false;
    };
    duplicate = {
      imports = [enabled];
      badwater.ai.pi.packages = [
        {
          name = "ux-ui-agent-skills";
          package = pkgs.ux-ui-agent-skills;
        }
      ];
    };
  };
  summarize = extra: let
    c = (evaluate extra).config;
    failed = map (a: a.message) (builtins.filter (a: !a.assertion) c.assertions);
  in
    if failed != []
    then {inherit failed;}
    else {
      inherit failed;
      enabled = c.badwater.ai.pi.uxUiSkills.enable;
      selected =
        map (p: {
          inherit (p) name;
          output = toString p.package;
        })
        c.badwater.ai.pi.packages;
      packages = map toString c.home.packages;
      servers = c.badwater.ai.pi.mcpServers;
      activationNames = builtins.attrNames c.home.activation;
      fileNames = builtins.attrNames c.home.file;
    };
in
  lib.mapAttrs (_: summarize) cases
