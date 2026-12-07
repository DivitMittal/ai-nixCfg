{
  lib,
  pkgs,
  ai-nixCfg,
  customLib,
  ...
}: let
  customPkgs = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system};
  bunxCommand = name: pkg: "${customLib.mkBunxBin name pkg}/bin/${name}";
in {
  home.packages =
    [
      customPkgs.lightpanda

      ## agent-browser — headless browser automation CLI for AI agents.
      ## Prebuilt native release binary (pkgs/custom/agent-browser). The bunx
      ## wrapper hung because bunx skips the npm postinstall that links it.
      customPkgs.agent-browser
    ]
    ## terminal-browser — real browser rendered in the terminal (kitty graphics);
    ## `terminal-browser action` is an agent-browser compatible CLI.
    ++ lib.optional pkgs.stdenvNoCC.hostPlatform.isDarwin customPkgs.terminal-browser;

  # Lightpanda sends usage telemetry by default; opt out.
  home.sessionVariables.LIGHTPANDA_DISABLE_TELEMETRY = "true";

  programs.mcp.servers.playwright = {
    type = "stdio";
    command = bunxCommand "playwright-mcp" "@playwright/mcp";
    args = [];
  };
}
