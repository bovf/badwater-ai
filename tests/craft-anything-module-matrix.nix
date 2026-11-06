# Policy fixtures only; native Craft Anything acceptance uses the real producer.
{
  inputs,
  system ? "x86_64-linux",
}: let
  lib = inputs.nixpkgs.lib;
  fixtures = final: _: let
    package = name: final.runCommand name {} ''mkdir -p "$out"'';
  in {
    pi-coding-agent = package "pi-craft-anything-fixture";
    craft-anything = package "craft-anything-fixture";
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
            home.homeDirectory = "/tmp/craft-anything-policy-home";
            home.stateVersion = "25.11";
            badwater.ai.artcraft.packages.craft-anything = pkgs.craft-anything;
          }
          extra
        ];
    };
  enabled = {
    badwater.ai.pi = {
      enable = true;
      craftAnything.enable = true;
    };
  };
  cases = {
    defaultOff = {};
    baseline = {badwater.ai.pi.enable = true;};
    enabled = enabled;
    explicitConnect = {
      imports = [enabled];
      badwater.ai.pi.craftAnything.mcp.connect = true;
    };
    disabledPoison = {nixpkgs.overlays = lib.mkAfter [(_: _: {craft-anything = throw "disabled Craft Anything package forced";})];};
    piOff = {
      imports = [enabled];
      badwater.ai.pi.enable = lib.mkForce false;
    };
    missingPackage = {
      imports = [enabled];
      badwater.ai.artcraft.applications.craft-anything.package = null;
    };
    excludedApplication = {
      imports = [enabled];
      badwater.ai.artcraft.applications.craft-anything.enable = lib.mkForce false;
    };
    excludedMaster = {
      imports = [enabled];
      badwater.ai.artcraft.enable = lib.mkForce false;
    };
    excludeCodemode = {
      imports = [enabled];
      badwater.ai.pi.extraSettings.defaultTools = ["read"];
    };
    namespaceCollision = {
      imports = [enabled];
      badwater.ai.pi.mcpServers.craft_anything.command = "/fixture/other";
    };
    preserved = {
      imports = [enabled];
      badwater.ai.pi = {
        defaultProvider = "anthropic";
        defaultModel = "existing-model";
        extraSettings.compaction.keepRecentTokens = 9876;
        mcpServers.existing = {
          command = "/fixture/existing";
          exposure = "hidden";
        };
      };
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
      enabled = c.badwater.ai.pi.craftAnything.enable;
      selected = c.badwater.ai.artcraft.applications.craft-anything.enable;
      packages = map toString c.home.packages;
      servers = c.badwater.ai.pi.mcpServers;
      skills = lib.mapAttrs (_: f: toString f.source) (lib.filterAttrs (name: _: lib.hasPrefix ".pi/agent/skills/craft-anything/" name) c.home.file);
      activationNames = builtins.attrNames c.home.activation;
      preferences = {inherit (c.badwater.ai.pi) defaultProvider defaultModel extraSettings;};
    };
in
  lib.mapAttrs (_: summarize) cases
