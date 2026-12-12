# KiCad workflow policy

Consumes `kicad-pcb-workflow-nix` from the caller's `pkgs` overlay without adding a KiCad input to this flake. Every option defaults to `false` or `"off"`.

| Option under `badwater.ai.kicadWorkflow` | Effect |
| --- | --- |
| `runtime.enable` | Installs `pcb-workflow` on `x86_64-linux` |
| `kicadPackage` | Shared KiCad derivation (defaults to `pkgs.kicad.override { with3d = false; }` when runtime is enabled) |
| `freerouting.enable` | Switches `pcb-workflow` to include the packaged Freerouting JAR and JRE (does not make MCP writable) |
| `agents.{pi,opencode}.enable` | Links the 8 explicit-invocation skills into the enabled client (skills-only pulls no KiCad or Node runtime) |
| `agents.<client>.mcp` | `mode = "off"` (default) registers nothing; `mode = "readonly"` requires `runtime.enable` and an explicit `projectDir` string |

```nix
badwater.ai.kicadWorkflow = {
  runtime.enable = true;
  agents.pi.enable = true;
  agents.pi.mcp = {
    mode = "readonly";
    projectDir = "/home/example/boards/my-board"; # plain string, not a Nix path
  };
};
```

`projectDir` is written as a plain string into the MCP command arguments; Nix never copies or evaluates board files. The wrapper mounts only that folder read-only inside Bubblewrap. Local `pcb-workflow` CLI commands are not sandboxed and can modify boards when invoked.
