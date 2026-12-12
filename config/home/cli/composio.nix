## Composio: managed-auth gateway to 1000+ SaaS toolkits (Gmail, Slack, Notion...).
##
## A fallback, not a default. Purpose-built CLIs stay preferred for ad hoc
## tool use; reach for Composio only when no decent CLI exists or a task is
## worth handing to its hosted toolkits (free tier).
##
## Kept out of the always-on context on purpose:
## - CLI (`composio`) is on PATH everywhere; it costs no tokens. Agents that
##   can run shell commands discover it via `composio --help`.
## - No MCP server in the shared programs.mcp set and no global skill. Opt in
##   per agent/project when needed:
##     composio setup skill claude   |   composio setup --target codex
##
## One-time auth: `composio login` (then `composio whoami`).
{
  pkgs,
  ai-nixCfg,
  ...
}: let
  customPkgs = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system};
in {
  home.packages = [customPkgs.composio-cli];
}
