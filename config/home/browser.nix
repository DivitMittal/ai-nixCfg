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
  imports = [./lightpanda-token.nix];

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

  home.sessionVariables = {
    # Lightpanda sends usage telemetry by default; opt out.
    LIGHTPANDA_DISABLE_TELEMETRY = "true";
    # Make agent-browser drive Lightpanda (found on PATH via customPkgs.lightpanda).
    # No AGENT_BROWSER_EXECUTABLE_PATH, so `--engine chrome` still works when
    # a page needs full Chrome (profiles, headed mode).
    AGENT_BROWSER_ENGINE = "lightpanda";
  };

  # Local MCP spends nothing. The cloud server is the same tools over
  # streamable HTTP and bills usage. Codex registers it whenever this module
  # is on, and authenticates with whatever LP_TOKEN is in the environment.
  # Leave that variable unset to keep the cloud server from authenticating.
  # Do not put the token in this file.
  programs.mcp.servers.lightpanda = {
    type = "stdio";
    command = lib.getExe customPkgs.lightpanda;
    args = ["mcp" "--obey-robots"];
  };

  programs.mcp.servers.lightpanda-cloud = {
    type = "http";
    url = "https://euwest.cloud.lightpanda.io/mcp";
    bearer_token_env_var = "LP_TOKEN";
  };

  programs.mcp.servers.playwright = {
    type = "stdio";
    command = bunxCommand "playwright-mcp" "@playwright/mcp";
    args = [];
  };
}
