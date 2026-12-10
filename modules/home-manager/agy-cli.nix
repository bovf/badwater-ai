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
in {
  options.badwater.ai.agyCli.enable =
    lib.mkEnableOption "the pinned official Google Antigravity CLI (local-only, no login or automatic updates)";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = available;
        message = "badwater.ai.agyCli.enable requires nixpkgs' antigravity-cli on a supported platform.";
      }
    ];
    home.packages = lib.optional available managed;
    home.sessionVariables.PI_AGY_TETHER_CLI = lib.mkIf available (lib.mkDefault (lib.getExe managed));
  };
}
