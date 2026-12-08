{
  config,
  lib,
  pkgs,
  ai-nixCfg,
  customLib,
  ...
}: let
  customPkgs = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system};
  isX86Darwin = pkgs.stdenvNoCC.hostPlatform.system == "x86_64-darwin";
  activeTools = {
    inherit (customPkgs) jcode zoetrope cursor-agent;
    # zehn's zig source no longer builds on zig 0.15 or 0.17 (std.process.Init
    # was removed). Off until upstream builds again.
    grok =
      if isX86Darwin
      then customLib.mkBunxBin "grok" "@xai-official/grok@1.0.89"
      else customPkgs.grok;
    ax =
      if isX86Darwin
      then customLib.mkBunxBin "ax" "github:yusukebe/ax"
      else customPkgs.ax;
  };
  archivedTools =
    {
      inherit (customPkgs) zai;
      happy-coder =
        if isX86Darwin
        then pkgs.happy-coder
        else customPkgs.happy-coder;
      goose-cli =
        if isX86Darwin
        then pkgs.goose-cli
        else customPkgs.goose-cli;
      ## mmx-cli — MiniMax CLI (binary: mmx)
      mmx-cli = customLib.mkBunxBin "mmx" "mmx-cli";
      lazycodex = customLib.mkBunxBin "lazycodex" "lazycodex-ai";
    }
    // lib.optionalAttrs (!isX86Darwin) {inherit (customPkgs) terminal-use;};
in {
  options.aiCoding.installArchivedTools = lib.mkEnableOption "the optional archived coding CLI collection";

  config = {
    ## Keep Grok CLI state (auth.json, bin/) under XDG. jcode's grok-build
    ## provider reads and refreshes $GROK_HOME/auth.json too.
    home.sessionVariables.GROK_HOME = "${config.xdg.configHome}/grok";

    home.packages =
      lib.attrValues activeTools
      ++ lib.optionals config.aiCoding.installArchivedTools (lib.attrValues archivedTools);
  };
}
