# Craft Anything (disconnected by default)

`badwater.ai.pi.craftAnything.enable` installs the injected `craft-anything` GUI/CLI, links the explicit-only `/skill:craft-anything` skill, and registers a disabled MCP entry through `badwaterPiMcp`.

```nix
badwater.ai.artcraft.packages = builtins.removeAttrs
  inputs.artcraft-nix.packages.${pkgs.stdenv.hostPlatform.system} ["default"];
badwater.ai.pi = {
  enable = true;
  craftAnything.enable = true;
};
```

## Connection and tool scope

`badwater.ai.pi.craftAnything.mcp.connect` defaults to `false`. Activation declares the entry without starting `craft-anything-cli`; connect explicitly via `/mcp` when needed.

When connected, the server launches `craft-anything-cli --clean-room mcp` with no project, `--deep`, `--allow-run`, or all-tools flags. Exposure defaults to `hidden`, exposing only eight read tools via codemode: `list_toolsets`, `core_session_show`, `core_targets_list`, `core_unknowns_show`, `core_evidence_show`, `core_evidence_browse`, `core_investigation_show`, and `core_journal_read`.

Clean room is not an OS sandbox, and read-only tools can still surface sensitive local journals. Do not run upstream `setup` or `uninstall` against Nix-managed config, and note that `doctor` may contact configured AI backends.

## Tests

`tests/craft-anything-module-matrix.nix` and `tests/test_pi_craft_anything.mjs` verify lazy default-off evaluation, zero spawn while disabled, exact eight-tool exposure, and Clean-room enforcement.
