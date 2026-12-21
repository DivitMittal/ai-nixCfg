{
  lib,
  pkgs,
  config,
  options,
  ...
}: let
  ## `homebrew.*` comes from home-manager-brew, which the host must import.
  hasHomebrew = options ? homebrew;
in {
  ## GUI app casks (installed via brew-nix / home-manager-brew). They depend on
  ## the consuming host's brew-nix overlay (pkgs.brewCasks) and home-manager-brew
  ## module; the standalone `#ai` CLI shell disables this so it stays lean.
  options.aiNixCfg.guiApps.enable =
    lib.mkEnableOption "GUI application casks (Antigravity, Perplexity, …)"
    // {default = true;};

  config = lib.mkIf (config.aiNixCfg.guiApps.enable && pkgs.stdenv.isDarwin) (lib.mkMerge [
    {
      warnings = lib.optional (!hasHomebrew) ''
        aiNixCfg.guiApps.enable is true, but the home-manager-brew `homebrew` module is not imported. Claude Desktop will not be installed.
      '';

      programs.t3code = {
        enable = false;
        package = pkgs.brewCasks.t3-code;
        mutableUserSettings = true;
        mutableKeybindings = true;
        mutableClientSettings = true;
      };

      programs.antigravity = {
        enable = false;
        package = pkgs.brewCasks.antigravity;
        mutableExtensionsDir = true;
        profiles.default = {
          enableMcpIntegration = true;
        };
      };

      home.packages = lib.attrsets.attrValues {
        #inherit (customPkgs) Perplexity-bin;

        ## Disabled in favor of ChatGPT on the web.
        #chatgpt = pkgs.brewCasks.chatgpt.override (
        #  lib.optionalAttrs pkgs.stdenv.hostPlatform.isx86_64 {variation = "tahoe";}
        #);
      };
    }

    ## Claude Desktop uses auto-updates and real /Applications installs, so it
    ## goes through home-manager-brew (`homebrew.casks`) rather than brew-nix.
    (lib.optionalAttrs hasHomebrew {
      homebrew.casks = ["claude"];
    })
  ]);
}
