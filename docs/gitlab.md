# GitLab integration

`badwater.ai.pi.gitlab` installs `pkgs.badwater-gitlab`'s managed `glab` CLI and explicit skill, and registers GitLab's native HTTPS MCP endpoint through `badwaterPiMcp`.

```nix
badwater.ai.pi = {
  enable = true;
  gitlab = {
    enable = true;
    host = "gitlab.example.com"; # DNS hostname only, no scheme or path
    mcp.connect = false;         # stays disabled until enabled in /mcp or set true
  };
};
```

Only `glab` enters `PATH`; the skill package links separately under `~/.pi/agent/nix-packages/badwater-gitlab`. Disabled configuration stays lazy and does not evaluate the package.

## MCP exposure and authentication

`badwaterPiMcp` writes `badwater-gitlab` pointing at `https://<host>/api/v4/mcp` with `enabled = false` by default, `exposure = "hidden"`, and 17 exact read-only tools exposed via codemode. Write tools, unknown tools, artifacts, raw GraphQL, and Duo execution stay hidden.

Enable and authenticate manually through `/mcp` (or set `mcp.connect = true` if you want startup connection). Managed switches reapply `mcp.connect`; Pi's project-level enable override persists separately. OAuth state survives same-endpoint merges, and endpoint changes with existing auth fail closed. Authenticate `glab` independently with `glab auth login`; never copy CLI tokens into Nix or MCP config.

## Tests

`tests/gitlab-module-matrix.nix` and `tests/test_pi_gitlab.mjs` verify lazy disabled behavior, zero network requests while disabled, exact 17-tool read exposure, and merge preservation.
