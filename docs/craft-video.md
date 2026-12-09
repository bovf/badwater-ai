# Craft selections and native MCP

The Craft application policy is imported through `homeManagerModules.default`/`ai`.
Native packages remain **artcraft-nix** outputs. Shared CLI/MCP/model/skill packaging
remains **pi-nix**. No global overlay, compiler/font follows, app repackaging or
per-application flakes are added. Inject exact producer outputs:

```nix
badwater.ai.artcraft.packages = builtins.removeAttrs
  inputs.artcraft-nix.packages.${pkgs.stdenv.hostPlatform.system} [ "default" ];
```

No ArtCraft input exists in this policy flake; injection avoids an invented follows
and consumer/producer package identity drift. Consumers must keep producer pins and
non-free opt-in intact. New ArtCraft selections are default-off, including ArtCraft's
non-free/source-available frontend. Packaging licenses do not grant cache publication
or redistribution permission.

## General module (`badwater.ai.artcraft`)

`enable` selects installation independently of Pi. Applications:
`artcraft`, `cadcraft`, `deckcraft`, `designcraft`, `effectcraft`, `filmcraft`,
`gridcraft`, `lightcraft`, `pdfcraft`, `photocraft`, `soundcraft`, `vectorcraft`,
`wordcraft`, `figcraft`, `texturecraft`, `materialcraft`, `craft-anything`. Each `applications.<name>.enable` defaults false. `applications.all`
is convenience defaults only; explicit false wins:

```nix
badwater.ai.artcraft = {
  enable = true;
  applications.all = true;
  applications.artcraft.enable = false;
};
```

`mcp.enable` is off by default and independent of installation. Its default
application list is unchanged: the original verified companions that are
installed. To enable **only FigCraft**, set `mcp.enable = true` and
`mcp.applications = ["figcraft"]` in a home with FigCraft and Pi already selected.
This requires the `pi-nix` launcher with `supportsFigCraft` metadata. The entry
is `craft-figcraft`; it serves selected local document tools through the existing
Pi MCP owner, not a Figma connector. Generic commands, plugins, collaboration,
desktop attachment and live screenshots are not exposed. With no read roots
the server opens only documents in its own output folder (by default
`$XDG_DATA_HOME/badwater/craft/figcraft`). Native FigCraft automation roots are
enforced as well as the existing filesystem/network sandbox.

ArtCraft has no verified companion MCP; TextureCraft and MaterialCraft remain
unselected for MCP. Craft Anything uses its [separate disconnected Pi integration](craft-anything.md).
Exact-release runtime coverage belongs to the producer's validation/capability matrix,
not historical proof attributed to updated binaries.
The launcher uses private per-application HOME/XDG/output state and no network/live
GUI/config/auth. Raw roots are read-only; native writes belong to per-app derived
state. Startup/list does not invoke analysis/models/edit/export. Native informational
banners and the one exact healthy LightCraft load report are retained in
`startup.log`; other diagnostics are not suppressed.

## Retired Pi video integration

The former `badwater.ai.pi.videoEditing` option was removed. Remove that declaration from older consumers. No directory creation, cleanup, model selection or data migration runs. The general Craft options above and the disconnected Craft Anything integration are unchanged.