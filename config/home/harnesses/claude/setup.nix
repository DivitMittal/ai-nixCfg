{
  pkgs,
  lib,
  options,
  ai-nixCfg,
  customLib,
  ...
}: let
  customPkgs = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system};
in {
  programs.claude-code =
    {
      enable = true;
      # llm-agents.nix (customPkgs' source) doesn't build claude-code for
      # x86_64-darwin, and nixpkgs 26.11 dropped the platform, so run the
      # npm release via bun x there (tier 1 of the bunx>uvx>zbx>brew cascade).
      package =
        if pkgs.stdenvNoCC.hostPlatform.system == "x86_64-darwin"
        then customLib.mkBunxBin "claude" "@anthropic-ai/claude-code@latest"
        else customPkgs.claude-code;
    }
    # Like codex's mutableUserSettings: merge declared keys into writable
    # settings.json / plugins/known_marketplaces.json at activation, so
    # /plugin, /config and marketplaces added at runtime keep working.
    # Consumers pinning an older home-manager (e.g. infra-nixCfg) lack the
    # option, so only set it where it exists.
    // lib.optionalAttrs (options.programs.claude-code ? mutableSettings) {
      mutableSettings = true;
    };
}
