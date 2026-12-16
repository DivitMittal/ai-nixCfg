## gflow-cli: Google Flow MCP server and CLI (Veo 3.1 / Omni video, Nano Banana images).
##
## Kept out of the always-on context on purpose, same as Higgsfield:
## - CLI (`gflow`, `gflow-cli`, `flow`) is on PATH everywhere; it costs no tokens.
##   Runs from PyPI via uv with `chain` and `tts` extras; telemetry and the
##   PyPI update check default off (bump the pin with `pkgs-update`).
## - The Claude Code plugin (skills + MCP server) ships as the `gflow-skills`
##   marketplace and is NOT enabled globally. Video generation spends your own
##   Google Flow credits, so opt in per project:
##     claude plugin install gflow@gflow-cli --scope project
##   Or register the MCP server per client (add `--no-spend` for a server that
##   never registers credit-spending tools):
##     claude mcp add gflow -- gflow mcp run --no-spend
##
## One-time auth (uses system Chrome): `gflow auth login --browser chrome`
## (then `gflow auth status` / `gflow doctor`).
{
  pkgs,
  options,
  ai-nixCfg,
  ...
}: let
  customPkgs = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system};
  marketplace = customPkgs.gflow-skills;
in {
  home.packages = [
    customPkgs.gflow-cli
    marketplace
  ];

  # Same mutableSettings fallback as Higgsfield: older home-manager links
  # known_marketplaces.json read-only, so register via settings.json there.
  programs.claude-code =
    if options.programs.claude-code ? mutableSettings
    then {marketplaces.gflow-cli = marketplace;}
    else {
      settings.extraKnownMarketplaces.gflow-cli.source = {
        source = "directory";
        path = "${marketplace}";
      };
    };
}
