{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkIf mkOption types;
  cfg = config.programs.zeroclaw;
  toml = pkgs.formats.toml {};
  stateDir = "${config.xdg.stateHome}/zeroclaw";
  configFile = toml.generate "zeroclaw-config.toml" ({schema_version = 4;} // cfg.settings);
  package = pkgs.writeShellScriptBin "zeroclaw" ''
    export ZEROCLAW_CONFIG_DIR=${lib.escapeShellArg stateDir}
    ${lib.concatStringsSep "\n" (lib.mapAttrsToList (target: source: ''
        if [[ -n "''${${source}:-}" ]]; then
          export ${target}="''${${source}}"
        fi
      '')
      cfg.environmentAliases)}
    exec ${lib.getExe cfg.package} "$@"
  '';
  variable = types.strMatching "[A-Za-z_][A-Za-z0-9_]*";
in {
  options.programs.zeroclaw = {
    enable = lib.mkEnableOption "ZeroClaw personal agent";
    package = mkOption {
      type = types.package;
      description = "ZeroClaw package to install.";
    };
    settings = mkOption {
      type = toml.type;
      default = {};
      description = "Declarative ZeroClaw TOML settings. Keep credentials out of the Nix store.";
    };
    documents = mkOption {
      type = types.attrsOf types.lines;
      default = {};
      description = "Workspace documents for the assistant agent, keyed by filename.";
    };
    environmentAliases = mkOption {
      type = types.attrsOf variable;
      default = {};
      description = "Map ZeroClaw environment variable names to existing runtime variable names.";
    };
  };
  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = lib.all (name: builtins.match "ZEROCLAW_[A-Za-z0-9_]+" name != null) (builtins.attrNames cfg.environmentAliases);
        message = "ZeroClaw environment aliases must target ZEROCLAW_ variables.";
      }
    ];
    home.packages = [package];
    # The runtime expects config.toml beside its mutable data. Expose the
    # same immutable file in both locations, without linking a whole directory.
    xdg.configFile."zeroclaw/config.toml" = mkIf (cfg.settings != {}) {source = configFile;};
    home.file =
      lib.mapAttrs' (name: text: lib.nameValuePair "${stateDir}/agents/assistant/workspace/${name}" {inherit text;}) cfg.documents
      // lib.optionalAttrs (cfg.settings != {}) {
        "${stateDir}/config.toml".source = configFile;
      };
  };
}
