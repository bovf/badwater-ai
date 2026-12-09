# KiCad workflow home policy

This module consumes the `kicad-pcb-workflow-nix` overlay from the caller's `pkgs`; this policy flake does not pin it or depend on `pi-nix` for CAD. Everything is off by default. It neither installs via npm/pip nor runs a project on activation.

| Under `badwater.ai.kicadWorkflow` | Behavior |
| --- | --- |
| `runtime.enable` | Add `pcb-workflow` on x86_64 Linux. No agent or GUI opt-in is implied. |
| `kicadPackage` | Defaults to `pkgs.kicad.override { with3d = false; }` only for an enabled native runtime. To expose the desktop, add the same selected package to the home. |
| `freerouting.enable` | Select the CLI with the packaged router and JRE, only with the native runtime. It does not change MCP permissions. |
| `agents.{pi,opencode}.enable` | Expose the producer's eight sibling skills to the selected, already-enabled client. Skills-only does not select KiCad, Node, Java, or an MCP process. |
| `agents.<client>.mcp` | `mode = "off"` (default) does not declare a server. `mode = "readonly"` also requires the runtime and a dedicated `projectDir` for **that** client. |

For example, to opt only Pi into a project after approval:

```nix
badwater.ai.kicadWorkflow = {
  runtime.enable = true;
  agents.pi.enable = true;
  agents.pi.mcp = {
    mode = "readonly";
    projectDir = "/home/example/boards/test carrier"; # string, not a Nix path
  };
};
```

The path is a nonsecret string in generated configuration; files are not evaluated, imported or copied by the module. Only the producer's `bin/kicad-mcp --project DIR` is registered. Its launcher validates the real project and mounts it read-only when explicitly used. No current-directory fallback, HTTP bridge, service or second Pi MCP writer is installed. Other KiCad CLI commands can edit/export an approved project and are **not** sandboxed. Disabling the feature removes its managed entries, not project data or user-owned MCP servers. Connect neither agent unless you intend it to access the selected folder.
