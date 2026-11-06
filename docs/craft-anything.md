# Craft Anything — managed, disconnected by default

The `artcraft-nix` producer builds the Storytold GUI/CLI; this repository owns
only Home Manager selection, the explicit-only Pi skill and its MCP declaration.
There is no new daemon, Pi startup extension, installer or credential owner.

```nix
badwater.ai.artcraft.packages = builtins.removeAttrs
  inputs.artcraft-nix.packages.${pkgs.stdenv.hostPlatform.system} ["default"];
badwater.ai.pi.enable = true;
badwater.ai.pi.craftAnything.enable = true;
```

This additively selects the exact producer `craft-anything` output, respecting
explicit master/app disablement. The feature is default-off; the consumer opts
in only Heavy/Spy. WSL, secondary users and Darwin do not inherit it. Other new
suite apps (FigCraft, TextureCraft, MaterialCraft) are installable but do not
implicitly extend the twelve verified private-namespace Craft/video backends.
The existing non-free ArtCraft studio remains a different application and stays
excluded from those consumer installations and binary publication.

## Permission and connection boundaries

Pi's builtin MCP remains the sole additive/dry-run-aware config/auth owner.
`badwater.ai.pi.craftAnything.mcp.connect` defaults **false**. Installation and
activation only declare the disabled entry; no Craft Anything process starts.
A human can explicitly connect through `/mcp`; managed switches reapply the
configured state. A trusted project override requires separate approval.

The command is `craft-anything-cli --clean-room mcp`. It supplies no project,
`--deep`, `--allow-run`, `--inbox` or all-tools flag, and overrides the inherited
all-tools environment switch. Eight exact reads are exposed through codemode:
`list_toolsets`, `core_session_show`, `core_targets_list`, `core_unknowns_show`,
`core_evidence_show`, `core_evidence_browse`, `core_investigation_show`,
`core_journal_read`. The server default is hidden; writes, setup/provider tools,
new identifiers and unreviewed read-only hints do not become visible.

Read-only does not mean data-sharing permission: evidence/journals can contain
private content. Targets, reading/sharing, screenshots, external network/devices,
plugins, account/model use, writes, command execution and rebuilds need explicit
scope. Clean room is not an OS sandbox. A connected server runs as the user,
loads that app's settings/plugins and writes its runtime logs.

Do not run upstream `setup`/`uninstall` against managed agent config. `doctor`
can contact configured AI backends; it is not a passive package-version check.
The [managed skill](../modules/home-manager/craft-anything/SKILL.md) is explicit-only
(`/skill:craft-anything`), not a grant of target or provider authority.

## Checks

[Policy matrix](../tests/craft-anything-module-matrix.nix) covers twelve cases on
all three declared systems: default-off/lazy package evaluation, disabled/explicit
connection, exact reads, exclusions, collisions and preference preservation.
[Installed Pi/synthetic stdio](../tests/test_pi_craft_anything.mjs) verifies zero
spawn while disabled, exact read exposure, hidden writes/unknowns despite hints,
sole builtin ownership, explicit skill and unchanged private fixture state.
With its optional real-producer CLI argument, that test additionally checks
installed Pi/Craft Anything stdio end-to-end: the eight reviewed reads, forced
Clean room and an empty target/project. This is metadata acceptance, not proof
of arbitrary engine targets or rebuilds. Producer validation separately records
real CLI/stdio and isolated GUI checks; providers/accounts/hardware still need
separate human acceptance.
