{
  config,
  options,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf mkOption types;

  cfg = config.aiNixCfg.voice;
  hasBrewCasks = pkgs ? brewCasks;
  hasVoiceCasks = hasBrewCasks && pkgs.brewCasks ? talon && pkgs.brewCasks ? handy;
  installCasks = cfg.installDarwinApps && pkgs.stdenv.isDarwin && hasVoiceCasks;
  ## `homebrew.*` comes from home-manager-brew, which the host must import.
  hasHomebrew = options ? homebrew;

  ## The talon cask is `sha256 = no_check` against an unversioned "latest" URL,
  ## so brew-nix can't fetch it purely; pin the hash here (talon-nix does the
  ## same for Linux). Bump with:
  ##   nix store prefetch-file https://talonvoice.com/dl/latest/talon-mac.dmg
  talonCask = pkgs.brewCasks.talon.overrideAttrs (_: {
    src = pkgs.fetchurl {
      url = "https://talonvoice.com/dl/latest/talon-mac.dmg";
      sha256 = "sha256-QC+LSsFy2XNg47YMN1PmUr2sxAj5K3lUf5bDThrLZ70=";
    };
  });
in {
  options.aiNixCfg.voice = {
    enable =
      mkEnableOption "voice input apps and Talon configuration"
      // {default = true;};

    installDarwinApps = mkOption {
      type = types.bool;
      default = pkgs.stdenv.isDarwin;
      description = "Install Darwin voice GUI apps through brew-nix casks when available.";
    };

    enableTalonCommunity = mkOption {
      type = types.bool;
      default = true;
      description = "Install talon-community into Talon's user directory.";
    };
  };

  config = mkIf cfg.enable (lib.mkMerge [
    {
      warnings =
        lib.optional (cfg.installDarwinApps && pkgs.stdenv.isDarwin && !hasVoiceCasks) ''
          aiNixCfg.voice.installDarwinApps is enabled, but pkgs.brewCasks.talon or pkgs.brewCasks.handy is unavailable. Handy and the Talon app cask will not be installed by this Home Manager evaluation.
        ''
        ++ lib.optional (!pkgs.stdenv.isDarwin && cfg.installDarwinApps) ''
          Darwin voice app casks (Talon, Handy) are currently managed only through the Darwin brew-nix cask path; no Linux Nix package is configured by aiNixCfg.voice.installDarwinApps.
        ''
        ++ lib.optional (cfg.installDarwinApps && pkgs.stdenv.isDarwin && !hasHomebrew) ''
          aiNixCfg.voice.installDarwinApps is enabled, but the home-manager-brew `homebrew` module is not imported. Wispr Flow will not be installed.
        '';

      programs.talon = {
        enable = true;
        inherit (cfg) enableTalonCommunity;
        files."custom/custom.talon".source = ./talon/custom.talon;
      };
    }

    (mkIf installCasks {
      ## Handy offline speech-to-text
      home.packages = [
        (pkgs.brewCasks.handy.override {variation = "tahoe";})
      ];

      ## programs.talon installs its package; on Darwin talon-nix has none
      programs.talon.package = talonCask;
    })

    ## Wispr Flow needs a real /Applications install for macOS TCC permissions
    ## and auto-updates, which brew-nix's read-only store symlinks can't satisfy,
    ## so it goes through real Homebrew (home-manager-brew) when available.
    (lib.optionalAttrs hasHomebrew (mkIf (cfg.installDarwinApps && pkgs.stdenv.isDarwin) {
      homebrew.casks = ["wispr-flow"];
    }))
  ]);
}
