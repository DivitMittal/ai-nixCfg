{
  config,
  lib,
  ...
}: {
  ## Atuin Threads keybindings for Fish.
  ## Home Manager's programs.atuin init defines `_atuin_ai_resume` but omits the
  ## Ctrl+T binding; bind Ctrl+T (global) and Alt+T (workspace-scoped) here,
  ## where neither conflicts with existing fzf.fish (Alt-f/l/p/r/s/v) or Atuin
  ## history (Ctrl+R) bindings.
  programs.fish = lib.mkIf config.programs.fish.enable {
    interactiveShellInit = lib.mkAfter ''
      if functions -q _atuin_ai_resume
        if string match -q '4.*' $version
          bind ctrl-t _atuin_ai_resume
          bind -M insert ctrl-t _atuin_ai_resume
          bind alt-t '_atuin_ai_resume --filter-mode workspace'
          bind -M insert alt-t '_atuin_ai_resume --filter-mode workspace'
        else
          bind \ct _atuin_ai_resume
          bind -M insert \ct _atuin_ai_resume
          bind \et '_atuin_ai_resume --filter-mode workspace'
          bind -M insert \et '_atuin_ai_resume --filter-mode workspace'
        end
      end
    '';
  };
}
