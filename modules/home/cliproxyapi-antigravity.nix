## Antigravity for CLIProxyAPI: the adeebahmad01/cliproxy-antigravity plugin,
## which runs Google's official Antigravity CLI (`agy`) inside the proxy, by
## `agy -p` per request or a resident `agy acp`. Clients keep the proxy's URL
## and API key and pick `agy/<model>` (or the unprefixed model).
##
## Off by default. The plugin is a CGO shared library, and the CLIProxyAPIPlus
## `no-plugin` builds this repo packages (and T3 runs) cannot load it, so
## enabling it also needs a plugin-capable `programs.cliproxyapi.package`.
##
## Accounts stay with `agy`: sign in from the proxy's management panel, which
## creates one agy home per account under `accountsDir`, or point a `type: agy`
## auth file at an existing signed-in home. No tokens go through this module.
{
  config,
  lib,
  pkgs,
  ai-nixCfg,
  ...
}: let
  inherit (lib) mkEnableOption mkIf mkOption types literalExpression;
  proxy = config.programs.cliproxyapi;
  cfg = proxy.plugins.antigravity;
  pluginDir = "${config.xdg.dataHome}/cliproxyapi/plugins";
in {
  options.programs.cliproxyapi.plugins.antigravity = {
    enable = mkEnableOption ''
      the cliproxy-antigravity plugin, which serves models through the official
      Antigravity CLI. Needs a CLIProxyAPI build with plugin support; the
      default cliproxyapi-plus `no-plugin` build cannot load it'';

    package = mkOption {
      type = types.nullOr types.package;
      default = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system}.cliproxy-antigravity or null;
      defaultText = literalExpression "ai-nixCfg.packages.\${system}.cliproxy-antigravity";
      description = "Package providing the plugin library.";
    };

    agyPackage = mkOption {
      type = types.nullOr types.package;
      default = config.programs.antigravity-cli.package or null;
      defaultText = literalExpression "config.programs.antigravity-cli.package";
      description = "Official Antigravity CLI (`agy`) the plugin runs.";
    };

    mode = mkOption {
      type = types.enum ["print" "acp"];
      default = "print";
      description = ''
        `print` runs `agy -p` per request. `acp` keeps a resident `agy acp`
        per account home and reuses sessions for prompt-cache hits.
      '';
    };

    accountsDir = mkOption {
      type = types.str;
      default = "${config.xdg.dataHome}/cliproxyapi/agy-accounts";
      defaultText = literalExpression ''"''${config.xdg.dataHome}/cliproxyapi/agy-accounts"'';
      description = "Directory holding one agy home per account added from the management panel.";
    };

    settings = mkOption {
      inherit (pkgs.formats.yaml {}) type;
      default = {};
      example = literalExpression ''{ workdir = "/home/me/src/project"; enforce_limits = true; }'';
      description = "Extra keys for `plugins.configs.cliproxy-antigravity`, as upstream documents them.";
    };
  };

  config = mkIf (proxy.enable && cfg.enable) {
    assertions = [
      {
        assertion = cfg.package != null;
        message = "programs.cliproxyapi.plugins.antigravity has no package for ${pkgs.stdenvNoCC.hostPlatform.system}.";
      }
      {
        assertion = cfg.agyPackage != null;
        message = "programs.cliproxyapi.plugins.antigravity.agyPackage must point at the Antigravity CLI (agy).";
      }
    ];

    warnings = lib.optional ((proxy.package.pname or "") == "cliproxyapi-plus") ''
      programs.cliproxyapi.plugins.antigravity is enabled, but programs.cliproxyapi.package
      is the CLIProxyAPIPlus no-plugin build, which cannot load the plugin. Use a
      CLIProxyAPI build with plugin support.
    '';

    xdg.dataFile."cliproxyapi/plugins/${cfg.package.pluginFile}".source = "${cfg.package}/lib/cliproxyapi/plugins/${cfg.package.pluginFile}";

    programs.cliproxyapi.settings.plugins = {
      enabled = true;
      dir = pluginDir;
      configs.cliproxy-antigravity =
        {
          enabled = true;
          binary_path = lib.getExe cfg.agyPackage;
          inherit (cfg) mode;
          accounts_dir = cfg.accountsDir;
        }
        // cfg.settings;
    };
  };
}
