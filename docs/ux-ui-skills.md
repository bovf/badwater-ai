# Managed UX/UI Pi skills

```nix
badwater.ai.pi = {
  enable = true;
  uxUiSkills.enable = true;
};
```

This default-off Linux option selects the producer's `pkgs.ux-ui-agent-skills`,
appends one stable Pi package at `~/.pi/agent/nix-packages/ux-ui-agent-skills`,
and installs only its `cliPackage` runner on PATH. A custom package must provide
that derivation and 23 unique `ux-ui-` skill names. Pi is required. Disabled
configurations do not evaluate the package; unsupported-platform opt-ins fail.
Same name/output selections deduplicate through the existing registry contract.

The 23 namespaced skills include `ux-ui-design-code`, `ux-ui-design-review`,
`ux-ui-a11y-audit`, `ux-ui-design-tokens` and `ux-ui-gate`. Invoke with Pi's normal
`/skill:ux-ui-<name>`. Nine upstream user-only flags stay user-only. Claude-only
critique/fork, observe/hooks and scaffold-project are not enabled. Raw Claude
reference files in the kit never become global agent configuration.

There is no MCP entry, new writer/service, automatic command/browser launch,
model/provider/default-tool/context change, or replacement of existing skills
or package order. Source/token/reference paths are immutable. The managed runner
uses declared Nix Chromium rather than claiming upstream Google Chrome baseline
results; missing resources fail instead of becoming measured passes. The kit
self-check is not a project audit. No runtime dependency/spec installers or CDN
fallback are supplied. Renderer outputs must name a new directory, never an
existing path that upstream would remove.

Installation grants no Figma/account, target/network, GUI capture, data/image
sharing, model/provider, delegation, commit or release authority. These tools
are not an OS sandbox. Follow user/project permissions and use synthetic evidence
first. Existing KWallet, other agents, screenshot/MCP ownership and private modes
are unchanged. Consumer selection is only the primary Heavy/Spy homes; WSL,
Sniper and Darwin stay off.

Tests: `tests/ux-ui-skills-module-matrix.nix` accepts caller-owned nixpkgs and
Home Manager inputs for x86_64-linux/aarch64-linux/aarch64-darwin. Pass its JSON
plus a `system` field to `tests/test_ux_ui_skills_policy.py`. Cases cover default
off/poison laziness, prerequisites, bad metadata, explicit disable, duplicate
selection and no MCP/writer changes. Producer installed/native discovery and
private synthetic browser checks are separate; no activation or real project/
account acceptance is claimed. Keep private test-branch publication until final
operator approval.
