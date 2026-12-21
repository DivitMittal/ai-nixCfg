{
  pkgs,
  ai-nixCfg,
  ...
}: {
  home.packages = [ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system}.ibm-bob];
}
