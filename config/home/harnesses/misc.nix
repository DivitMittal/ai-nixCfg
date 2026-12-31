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
    # jcode is installed (wrapped for Rex) by programs.jcode in harnesses/jcode/setup.nix.
    inherit (customPkgs) zoetrope showagent;
    # llm-agents.nix dropped cursor-agent; nixpkgs' cursor-cli installs the same command.
    cursor-agent =
      if isX86Darwin
      then customPkgs.cursor-agent
      else pkgs.cursor-cli;
    grok =
      if isX86Darwin
      ## Prefer Grok's self-updating native binary so auth refresh never waits
      ## on bunx resolving the npm package; bunx only bootstraps a fresh host.
      then
        pkgs.writeShellScriptBin "grok" ''
          native="''${GROK_HOME:-$HOME/.grok}/bin/grok"
          if [ -x "$native" ]; then exec "$native" "$@"; fi
          exec ${customLib.mkBunxBin "grok" "@xai-official/grok@1.0.116"}/bin/grok "$@"
        ''
      ## The Linux package also ships agent/cursor-agent launchers, which
      ## collide with cursor-cli. Expose only grok itself.
      else
        pkgs.runCommand "grok-${customPkgs.grok.version or "bin"}" {meta.mainProgram = "grok";} ''
          mkdir -p $out/bin
          ln -s ${customPkgs.grok}/bin/grok $out/bin/grok
        '';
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
    # Keep upstream SKILL.md files outside all harness discovery paths.
    home.file.".local/share/mattpocock-skills".source = let
      src = pkgs.fetchFromGitHub {
        owner = "mattpocock";
        repo = "skills";
        rev = "7dd7987c1ed67ba8703b93955830fc755546ec21";
        hash = "sha256-XdcE8AtB1Dfo+TeKo3cHxEHLbrZ8tkifE7/4ZStBIWo=";
      };
    in "${src}/skills";

    ## Keep Grok CLI state (auth.json, bin/) under XDG. jcode's grok-build
    ## provider reads and refreshes $GROK_HOME/auth.json too.
    home.sessionVariables.GROK_HOME = "${config.xdg.configHome}/grok";

    home.packages =
      lib.attrValues activeTools
      ++ lib.optionals config.aiCoding.installArchivedTools (lib.attrValues archivedTools);
  };
}
