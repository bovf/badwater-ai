# UX/UI Pi skills policy

```nix
badwater.ai.pi = {
  enable = true;
  uxUiSkills.enable = true; # Linux only, default false
};
```

Links `pkgs.ux-ui-agent-skills` at `~/.pi/agent/nix-packages/ux-ui-agent-skills` and adds only `ux-ui-skill-run` to `PATH`. Disabled homes stay lazy and never evaluate the package.

The package exposes 23 `ux-ui-*` skills (keeping 9 user-only flags and excluding Claude-only workflows) with no MCP server, hooks, startup browser launch, or changes to existing Pi settings. `ux-ui-skill-run` uses nixpkgs Playwright/Chromium and local hash-checked specs rather than upstream Chrome or CDN downloads, and runs with normal user permissions (no OS sandbox).

Policy coverage lives in `tests/ux-ui-skills-module-matrix.nix` and `tests/test_ux_ui_skills_policy.py`.
