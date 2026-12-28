{
  config,
  lib,
  pkgs,
  ai-nixCfg,
  ...
}: let
  proxy = config.programs.cliproxyapi;
  common = import ../_common {inherit lib;};
  jcode = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system}.jcode;
  jcodeHome = config.home.sessionVariables.JCODE_HOME or "${config.home.homeDirectory}/.jcode";
  jcodeHomeRel = lib.removePrefix "${config.home.homeDirectory}/" jcodeHome;

  ## Rex (built on libghostty) supports Kitty graphics, but jcode picks its
  ## image protocol from terminal names (kitty, ghostty, WezTerm, iTerm2) and
  ## doesn't recognise Rex (TERM_PROGRAM=rex, TERM=xterm-256color, or
  ## xterm-rex once its terminfo is installed), so it falls back to half-block
  ## text and shows Mermaid source. Inside Rex, make jcode query the terminal.
  ## The wrapper execs the store binary directly so the launcher still finds
  ## its payload next to itself.
  jcodeRexAware = pkgs.symlinkJoin {
    name = "jcode-${jcode.version}";
    paths = [
      (pkgs.writeShellScriptBin "jcode" ''
        if [ "''${TERM_PROGRAM-}" = rex ] || [ -n "''${REX_SESSION-}" ] || [ "''${TERM-}" = xterm-rex ]; then
          export JCODE_MERMAID_PICKER_PROBE="''${JCODE_MERMAID_PICKER_PROBE-1}"
        fi
        exec ${lib.getExe jcode} "$@"
      '')
      jcode
    ];
    inherit (jcode) meta;
    passthru = {inherit (jcode) version;};
  };
in {
  home.file."${jcodeHomeRel}/skills/pocock/SKILL.md".text =
    common.lib.mkYamlFrontmatter common.skills.skillMeta.pocock
    + common.skills.readSkill "pocock";

  ## Without a pin, jcode picks the highest-ranked model in Copilot's catalog,
  ## which plans without model choice reject. settings.default_model applies to
  ## every provider, so it can't pin Copilot alone.
  home.sessionVariables.JCODE_COPILOT_MODEL = "gpt-4.1";

  programs.jcode = {
    enable = true;
    package = jcodeRexAware;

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
