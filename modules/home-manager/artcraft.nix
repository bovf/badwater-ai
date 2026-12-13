{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.badwater.ai.artcraft;
  registry = import ./craft-applications.nix;
  inherit (registry) names;
  selected = builtins.filter (name: cfg.applications.${name}.enable) names;
  verified = registry.nativeMcp ++ registry.explicitNativeMcp;
  figcraftReady =
    !(builtins.elem "figcraft" cfg.mcp.applications)
    || (cfg.mcp.package != null && (cfg.mcp.package.supportsFigCraft or false));
  # Local document tools only; plugin, collaboration and generic command dispatch stay hidden.
  figcraftTools = ["create_node" "export" "get_node" "inspect_document" "open_file" "redo" "save_file" "select" "set_properties" "type_text" "undo"];
  exposureType = lib.types.enum ["codemode" "deferred" "direct" "hidden"];
  server = name: let
    application = cfg.applications.${name};
    settings = pkgs.writeText "craft-${name}-mcp.json" (builtins.toJSON {
      application = name;
      command = "${application.package}/bin/${name}-cli";
      inherit (cfg.mcp) readRoots writeRoot;
    });
  in
    {
      command = "${cfg.mcp.package}/bin/badwater-craft-mcp";
      args = ["${settings}"];
      exposure =
        if name == "figcraft"
        then "hidden"
        else cfg.mcp.exposure;
    }
    // lib.optionalAttrs (name == "figcraft") {
      description = "Headless FigCraft for local documents; no desktop attachment, network, Figma account or live share.";
      toolExposure = lib.genAttrs figcraftTools (_: cfg.mcp.exposure);
    };
in {
  options.badwater.ai.artcraft = {
    enable = lib.mkEnableOption "independently selected Craft applications from the existing artcraft-nix producer";
    packages = lib.mkOption {
      type = lib.types.attrsOf lib.types.package;
      default = {};
      description = "Inject exact artcraft-nix.packages for this system (remove its default alias). No producer nixpkgs/font/compiler follows or repackaging. Individual package overrides are optional.";
    };
    applications =
      {
        all = lib.mkEnableOption "all seventeen applications, including explicit non-free ArtCraft selection; individual false overrides this default";
      }
      // lib.genAttrs names (name:
        {
          enable = lib.mkEnableOption name;
          package = lib.mkOption {
            type = lib.types.nullOr lib.types.package;
            default = cfg.packages.${name} or null;
            description = "Exact producer ${name} output. Non-free licenses/notices and redistribution restrictions remain upstream-owned.";
          };
        }
        // lib.optionalAttrs (name == "pdfcraft") {
          defaultForPdf = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Register PdfCraft (ai.storyteller.pdfcraft.desktop) as the default Linux XDG handler for application/pdf only.";
          };
        });
    mcp = {
      enable = lib.mkEnableOption "verified native stdio MCP servers through Pi's builtin MCP (no GUI bridges or network endpoints)";
      applications = lib.mkOption {
        type = lib.types.listOf (lib.types.enum names);
        default = builtins.filter (name: builtins.elem name registry.nativeMcp) selected;
        description = "Selected verified private-namespace interfaces. FigCraft requires explicit selection and a supporting launcher; ArtCraft, TextureCraft and MaterialCraft are not admitted. Craft Anything has its separate disabled-by-default entry. Obtain permission for real media before sharing native tool content with a model.";
      };
      exposure = lib.mkOption {
        type = exposureType;
        default = "codemode";
      };
      package = lib.mkOption {
        type = lib.types.nullOr lib.types.package;
        default = pkgs.badwater-craft-mcp or null;
        description = "pi-nix's lightweight private namespace launcher, not a repackaged application suite.";
      };
      readRoots = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        description = "Explicit raw/document read roots; no implicit private-home access. Must be absolute, symlink-free and disjoint from writeRoot.";
      };
      writeRoot = lib.mkOption {
        type = lib.types.str;
        default = "${config.xdg.dataHome}/badwater/craft";
        description = "Persistent derived projects/private MCP settings; never removed on disablement.";
      };
    };
  };
  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      badwater.ai.artcraft.applications = lib.mkIf cfg.applications.all (lib.genAttrs names (_: {enable = lib.mkDefault true;}));
      home.packages = lib.unique (builtins.filter (p: p != null) (map (name: cfg.applications.${name}.package) selected));
      assertions =
        map (name: {
          assertion = cfg.applications.${name}.package != null;
          message = "badwater.ai.artcraft.applications.${name}.enable requires an exact producer package: inject badwater.ai.artcraft.packages or set this application's package.";
        })
        selected;
    })
    (lib.mkIf (pkgs.stdenv.hostPlatform.isLinux && cfg.enable && cfg.applications.pdfcraft.enable && cfg.applications.pdfcraft.defaultForPdf) {
      xdg.mimeApps.defaultApplications = {
        "application/pdf" = "ai.storyteller.pdfcraft.desktop";
      };
    })
    (lib.mkIf cfg.mcp.enable {
      assertions = [
        {
          assertion = cfg.enable && config.badwater.ai.pi.enable;
          message = "Craft MCP requires badwater.ai.artcraft.enable and badwater.ai.pi.enable; application installation alone does not require Pi.";
        }
        {
          assertion = pkgs.stdenv.hostPlatform.isLinux && cfg.mcp.package != null;
          message = "Craft MCP's verified private namespace launcher requires Linux and the pi-nix overlay.";
        }
        {
          assertion = lib.all (name: builtins.elem name verified && builtins.elem name selected) cfg.mcp.applications;
          message = "Craft MCP applications must be selected, verified private-namespace interfaces; ArtCraft has no verified companion CLI/MCP and new installations do not implicitly extend this boundary.";
        }
        {
          assertion = builtins.length (lib.unique cfg.mcp.applications) == builtins.length cfg.mcp.applications;
          message = "Craft MCP application names must be unique.";
        }
        {
          assertion = figcraftReady;
          message = "FigCraft MCP requires the pi-nix launcher with supportsFigCraft metadata.";
        }
      ];
    })
    (lib.mkIf (cfg.enable && cfg.mcp.enable && config.badwater.ai.pi.enable && pkgs.stdenv.hostPlatform.isLinux && cfg.mcp.package != null && figcraftReady && lib.all (name: cfg.applications.${name}.package != null) cfg.mcp.applications) {
      badwater.ai.pi.mcpServers = builtins.listToAttrs (map (name: {
          name = "craft-${name}";
          value = server name;
        })
        cfg.mcp.applications);
    })
  ];
}
