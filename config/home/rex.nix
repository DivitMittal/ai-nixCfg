{
  lib,
  options,
  ...
}: {
  # Rex ships the Claude Code resume rule. Narrow it rather than registering
  # another rule: never automatically relaunch a permissions-bypassing session.
  # https://www.superlogical.com/rex/docs/features/session-restore
  # The terminal module owns init.lua. Without it this module does nothing.
  config = lib.optionalAttrs (options ? termNixCfg.rex.agentConfig) {
    termNixCfg.rex.agentConfig = ''
      rex.set("resume.trust.claude.flags.--dangerously-skip-permissions", false)
    '';
  };
}
