{
  config,
  lib,
  ...
}: let
  pi = config.badwater.ai.pi;
  cfg = pi.craftAnything;
  application = config.badwater.ai.artcraft.applications.craft-anything;
  # Reviewed v0.3.0 read identifiers; writes, setup, providers and new tools stay hidden.
  readTools = [
    "list_toolsets"
    "core_session_show"
    "core_targets_list"
    "core_unknowns_show"
    "core_evidence_show"
    "core_evidence_browse"
    "core_investigation_show"
    "core_journal_read"
  ];
in {
  options.badwater.ai.pi.craftAnything = {
    enable = lib.mkEnableOption "the permission-first Craft Anything skill and connection-disabled MCP declaration (not setup, capture or model permission)";
    mcp.connect = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Explicitly allow startup connection; managed switches reapply this value. Connecting does not authorize targets, reads/sharing, providers, plugins, commands or rebuilds.";
    };
  };
  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = !cfg.enable || pi.enable;
          message = "badwater.ai.pi.craftAnything.enable requires badwater.ai.pi.enable.";
        }
        {
          assertion = !cfg.enable || (config.badwater.ai.artcraft.enable && application.enable && application.package != null);
          message = "Craft Anything Pi integration requires the selected exact producer craft-anything package; explicit disablement is respected.";
        }
      ];
    }
    (lib.mkIf cfg.enable {
      badwater.ai.artcraft = {
        enable = lib.mkDefault true;
        applications.craft-anything.enable = lib.mkDefault true;
      };
      home.file.".pi/agent/skills/craft-anything/SKILL.md".source = ./craft-anything/SKILL.md;
    })
    (lib.mkIf (cfg.enable && application.package != null) {
      badwater.ai.pi.mcpServers.craft-anything = {
        command = "${application.package}/bin/craft-anything-cli";
        args = ["--clean-room" "mcp"];
        env.CRAFT_ANYTHING_MCP_ALL_TOOLS = "0";
        enabled = cfg.mcp.connect;
        exposure = "hidden";
        toolExposure = lib.genAttrs readTools (_: "codemode");
        description = "Permission-first Craft Anything reads; connection disabled, Clean room forced, mutations/provider/setup/unknown tools hidden.";
      };
    })
  ];
}
