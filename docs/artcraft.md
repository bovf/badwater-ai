# Craft applications and native MCP

`badwater.ai.artcraft` installs Storytold applications injected from `artcraft-nix` and optionally exposes sandboxed headless MCP servers to Pi. Inject producer outputs directly so this flake does not pull a second toolchain or duplicate builds:

```nix
badwater.ai.artcraft = {
  enable = true;
  packages = builtins.removeAttrs
    inputs.artcraft-nix.packages.${pkgs.stdenv.hostPlatform.system} ["default"];
  applications.all = true;
  applications.artcraft.enable = false;
  mcp = {
    enable = true;
    applications = ["figcraft" "photocraft"];
  };
};
```

All 17 application toggles default to `false`. `applications.all = true` sets `lib.mkDefault true`, so `applications.artcraft.enable = false` keeps the unfree Tauri studio out of consumer installs and caches.

## Sandboxed MCP companions

`mcp.enable` is off by default and independent of desktop installation. Each selected app runs through `pi-nix`'s `badwater-craft-mcp` launcher with private per-app HOME/XDG directories, no network, no live GUI/auth access, read-only raw roots, and writable per-app output under `$XDG_DATA_HOME/badwater/craft/<app>`.

FigCraft requires `pi-nix`'s `supportsFigCraft` metadata and registers `craft-figcraft` as a local headless document server (not a Figma connector). When `mcp.readRoots` is empty, FigCraft reads only its own output folder. `craft-anything` uses its separate disconnected integration in [docs/craft-anything.md](craft-anything.md).
