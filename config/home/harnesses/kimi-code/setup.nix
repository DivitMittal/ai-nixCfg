{
  config,
  customLib,
  ...
}: {
  home.sessionVariables.KIMI_CODE_HOME = "${config.xdg.configHome}/kimi-code";

  ## Kimi Code CLI, npm-published as @moonshot-ai/kimi-code (bin: kimi). Not in
  ## nixpkgs or llm-agents.nix, so run it via bun x on every platform. Its
  ## postinstall only fetches an optional clipboard addon, so bunx skipping it
  ## is harmless (unlike agent-browser).
  home.packages = [(customLib.mkBunxBin "kimi" "@moonshot-ai/kimi-code")];
}
