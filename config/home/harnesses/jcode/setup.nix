{
  config,
  pkgs,
  ai-nixCfg,
  ...
}: let
  proxy = config.programs.cliproxyapi;
in {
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

    ## Keys go in `${config.programs.jcode.configDir}/provider-<name>.env`
    ## as `JCODE_PROVIDER_<NAME>_API_KEY=...`.
    providers = {
      ## The LAN-wide CLIProxyAPI on T3 (all OAuth accounts + API-key providers).
      cliproxy = {
        baseUrl = "${proxy.endpoint}/v1";
        defaultModel = "gpt-5.6-sol";
        models = ["gpt-5.6-sol" "claude-sonnet-4-6" "claude-opus-4-6-thinking" "gemini-3-flash"];
      };
      ## Subscribed OpenAI-compatible proxy, used directly so it still works
      ## when T3 is down.
      proxion.baseUrl = "https://api.proxion.in/v1";
    };
  };
}
