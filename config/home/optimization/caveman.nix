{
  pkgs,
  customLib,
  ...
}: {
  ## caveman: token-compression skill/plugin installer for Claude Code and other agents.
  home.packages = [(customLib.mkBunxBin "caveman" "github:JuliusBrussee/caveman")];
}
