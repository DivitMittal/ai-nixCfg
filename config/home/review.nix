{
  lib,
  pkgs,
  ai-nixCfg,
  ...
}: let
  customPkgs = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system};
in {
  home.packages = lib.attrsets.attrValues {
    # ai-nixCfg.inputs.lumen (jnsahaj/lumen's own flake) instantiates
    # unstable nixpkgs internally, which now hard-throws for x86_64-darwin;
    # fetch the upstream release binary directly there instead (see
    # pkgs/custom/lumen).
    # The upstream flake's cargo build needs libgit2 and fails against
    # current nixpkgs; only the darwin release binary is tracked, so drop it
    # on Linux until a linux binary is packaged.
    lumen =
      if pkgs.stdenvNoCC.hostPlatform.system == "x86_64-darwin"
      then customPkgs.lumen
      else null;
  };
}
