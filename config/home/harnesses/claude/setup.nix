{
  config,
  pkgs,
  lib,
  options,
  ai-nixCfg,
  customLib,
  ...
}: let
  customPkgs = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system};
  home = config.home.homeDirectory;
  # XDG location (home-manager's 26.11 default). HM exports CLAUDE_CONFIG_DIR
  # for any non-~/.claude path, and Claude then keeps .claude.json in it too.
  configDir = "${config.xdg.configHome}/claude";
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
    }
    # Older home-manager pins have no configDir option and stay on ~/.claude.
    // lib.optionalAttrs (options.programs.claude-code ? configDir) {
      configDir = lib.mkDefault configDir;
    };

  # showagent reads CLAUDE_HOME instead of HM's CLAUDE_CONFIG_DIR.
  home.sessionVariables = lib.mkIf (config.programs.claude-code.configDir or null != null) {
    CLAUDE_HOME = config.programs.claude-code.configDir;
  };

  # One-time move of legacy state before HM writes into the new dir. Never
  # overwrites anything already at the destination.
  home.activation.migrateClaudeToXdg = lib.mkIf (config.programs.claude-code.configDir or null == configDir) (
    lib.hm.dag.entryBefore ["writeBoundary"] ''
      if [ -d "${home}/.claude" ] && [ ! -L "${home}/.claude" ] && [ ! -e "${configDir}" ]; then
        run mkdir -p "$(dirname "${configDir}")"
        run mv "${home}/.claude" "${configDir}"
      fi
      if [ -f "${home}/.claude.json" ] && [ ! -e "${configDir}/.claude.json" ]; then
        run mkdir -p "${configDir}"
        run mv "${home}/.claude.json" "${configDir}/.claude.json"
      fi
      if [ -e "${home}/.claude" ] || [ -e "${home}/.claude.json" ]; then
        warnEcho "Legacy ~/.claude or ~/.claude.json still present; merge into ${configDir} by hand."
      fi
    ''
  );
}
