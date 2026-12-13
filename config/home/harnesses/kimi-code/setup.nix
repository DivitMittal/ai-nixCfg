{
  ai-nixCfg,
  pkgs,
  ...
}: {
  home.packages = [ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system}.kimi-code];
}
