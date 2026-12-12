# Screenshot MCP policy

```nix
badwater.ai.pi = {
  enable = true;
  screenshot.enable = true; # Linux only, default false
};
```

Enabling links the explicit `/skill:badwater-screenshot` package, puts only its `cliPackage` on `PATH`, and registers stdio server `badwater-screenshot` (`args = ["mcp"]`, codemode exposure) through `badwaterPiMcp`. Unsupported platforms or missing codemode support fail closed.

Server initialization is passive. Target enumeration, capture, KDE focus switching, Niri clipboard side effects, and returning image pixels to the model each require explicit tool arguments and user approval. See `pi-nix`'s [docs/screenshot.md](https://github.com/bovf/pi-nix/blob/main/docs/screenshot.md) for backend limits and capture storage.
