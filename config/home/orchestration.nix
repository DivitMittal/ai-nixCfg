{
  config,
  pkgs,
  lib,
  ai-nixCfg,
  customLib,
  ...
}: let
  customPkgs = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system};
  platform = pkgs.stdenvNoCC.hostPlatform;
  isX86Darwin = platform.system == "x86_64-darwin";

  ## gc-runtime-rex — Gas City's runtime provider for Rex (docbobo/rex-gascity):
  ## agent sessions run as native Rex panes instead of tmux panes. The pack's
  ## shim never searches PATH; it execs
  ## ${XDG_CACHE_HOME:-~/.cache}/rex-gascity/<version>/<os>-<arch>/gc-runtime-rex
  ## and downloads the release there on a miss. Linking the Nix-built binary at
  ## that path makes the first session start with no download. Import the pack
  ## at the same version per city:
  ##   gc import add https://github.com/docbobo/rex-gascity//pack --name rex --version <version>
  ##   gc import install && gc import check
  rexRuntime = customPkgs.gc-runtime-rex;
  rexRuntimeCache = let
    os =
      if platform.isDarwin
      then "darwin"
      else "linux";
    arch =
      if platform.isAarch64
      then "arm64"
      else "amd64";
    cacheDir = lib.removePrefix "${config.home.homeDirectory}/" config.xdg.cacheHome;
  in "${cacheDir}/rex-gascity/${rexRuntime.version}/${os}-${arch}/gc-runtime-rex";
in {
  programs.gnhf = {
    enable = true;
    # Align gnhf's auto-commits with this repo's Conventional Commits rule
    # (gnhf's default is "gnhf <iteration>: <summary>").
    settings.commitMessage.preset = "conventional";
  };

  home.file.${rexRuntimeCache}.source = lib.getExe rexRuntime;

  home.packages = lib.attrValues ({
      ## zeroshot — npm-published; bun x is tier 1 of the bunx>uvx>zbx>brew
      ## fallback cascade.
      zeroshot = customLib.mkBunxBin "zeroshot" "@the-open-engine/zeroshot";

      ### SDD
      ## Spec Kit
      # spec-kit = customPkgs.spec-kit;
      ## OpenSpec CLI
      openspec = customLib.mkUvxBin pkgs "openspec" "@fission-ai/openspec@latest";
      # openspec = customPkgs.openspec;
      ## OpenSpec UI — npm-published; llm-agents.nix has no x86_64-darwin
      ## packages at all, so run it via bun x there instead.
      openspecui =
        if isX86Darwin
        then customLib.mkBunxBin "openspecui" "openspecui"
        else customPkgs.openspecui;

      ## gc-runtime-rex on PATH too, for `gc-runtime-rex version` and for
      ## `gc runtime check` against a city that points at it directly.
      gc-runtime-rex = rexRuntime;
    }
    ### Complete Orchestration
    ## gascity — Gas City (binary: gc), the orchestration-builder SDK for
    ## multi-agent coding workflows. llm-agents.nix wraps it with beads, dolt
    ## and tmux. It has no x86_64-darwin build and no npm/pypi fallback, so it
    ## is skipped there.
    ## mardi-gras — terminal UI for Beads issue tracking, parade-style (binary:
    ## mg). Go binary, no x86_64-darwin build, no npm/pypi fallback, and no
    ## Homebrew formula either (checked formulae.brew.sh directly — not just
    ## asserted) — no fallback tier applies.
    // lib.optionalAttrs (!isX86Darwin) {inherit (customPkgs) gascity mardi-gras;});
}
