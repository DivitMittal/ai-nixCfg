{
  config,
  lib,
  pkgs,
  ai-nixCfg,
  ...
}: let
  proxy = config.programs.cliproxyapi;
  common = import ../_common {inherit lib;};
in {
  home.file.".jcode/skills/pocock/SKILL.md".text =
    common.lib.mkYamlFrontmatter common.skills.skillMeta.pocock
    + common.skills.readSkill "pocock";

  programs.jcode = {
    enable = true;
    package = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system}.jcode;

    settings = {
      features.check_updates = false; # Updates come from the Nix package pin.

      # Yazi preview scrolling and Vim-Cfg smart-splits focus.
      keybindings = {
        scroll_up = "alt+up";
        scroll_down = "alt+down";
        speed_increase = "ctrl+alt+up";
        speed_decrease = "ctrl+alt+down";
        scroll_page_up = "pageup";
        scroll_page_down = "pagedown";
        scroll_prompt_up = "alt+shift+up";
        scroll_prompt_down = "alt+shift+down";
        workspace_left = "ctrl+left";
        workspace_down = "ctrl+down";
        workspace_up = "ctrl+up";
        workspace_right = "ctrl+right";
      };
    };

    ## One profile: the LAN-wide CLIProxyAPI on T3. Every upstream (OAuth
    ## accounts, lappkart, proxion, z-ai, ...) is a model there, so the
    ## picker shows T3's full /v1/models catalog. No default or pinned models.
    ## Key: CLIPROXY_API_KEY, exported at shell startup from the agenix file
    ## (programs.cliproxyapi.remote.apiKeyFile), so nothing is kept on disk here.
    manageProviders = true;
    providers.cliproxy = {
      baseUrl = "${proxy.endpoint}/v1";
      apiKeyEnv = "CLIPROXY_API_KEY";
    };
  };
}
