{
  pkgs,
  customLib,
  ...
}: {
  ## caveman: token-compression skill/plugin installer for Claude Code and other agents.
  home.packages = [(customLib.mkBunxBin pkgs "caveman" "github:JuliusBrussee/caveman")];
}
