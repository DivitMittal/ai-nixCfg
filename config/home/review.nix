{
  lib,
  pkgs,
  ai-nixCfg,
  ...
}: let
  customPkgs = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system};
in {
  home.packages =
    # ai-nixCfg.inputs.lumen (jnsahaj/lumen's own flake) instantiates
    # unstable nixpkgs internally, which now hard-throws for x86_64-darwin,
    # so the darwin release binary is fetched directly (pkgs/custom/lumen).
    # Its flake build also needs libgit2 and fails on current nixpkgs, and no
    # linux binary is tracked yet, so lumen is darwin-only for now.
    lib.optional (pkgs.stdenvNoCC.hostPlatform.system == "x86_64-darwin") customPkgs.lumen;
}
