## treg: tool catalog and credential proxy for agents (4,600+ APIs/models + team tools).
##
## Kept out of the always-on context on purpose, same as Higgsfield and gflow:
## - CLI (`treg`) is on PATH everywhere; it costs no tokens.
##   Telemetry and background self-update default off (TREG_TELEMETRY=0,
##   TREG_NO_AUTO_UPDATE=1).
## - The Claude Code plugin marketplace (`treg`, from `treg-skills`) bundles the
##   core `treg` plugin (skill + hosted MCP at https://treg.to/mcp/) and workflow
##   plugins (`lead-signals`, `web-access`, `recruit`, `doomscroll`,
##   `review-analysis`, etc.), and is NOT enabled globally. Opt in per project:
##     claude plugin install treg@treg --scope project
##     claude plugin install web-access@treg --scope project
##   For non-Claude harnesses, either link a skill from `treg-skills` or run:
##     treg skill bootstrap --skills <names>
## - The hosted MCP server (https://treg.to/mcp/, OAuth or bearer token) is
##   deliberately absent from the shared programs.mcp set, which would load it
##   into every session of every assistant.
##
## Auth: TREG_TOKEN from config/home/provider-keys.nix (age secret ai/treg.age),
## exported in bash, zsh, and fish. `treg login` remains available for an
## interactive session.
{
  pkgs,
  options,
  ai-nixCfg,
  ...
}: let
  customPkgs = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system};
  marketplace = customPkgs.treg-skills;
in {
  home.packages = [customPkgs.treg];

  # Same mutableSettings fallback as Higgsfield/gflow: older home-manager links
  # known_marketplaces.json read-only, so register via settings.json there.
  programs.claude-code =
    if options.programs.claude-code ? mutableSettings
    then {marketplaces.treg = marketplace;}
    else {
      settings.extraKnownMarketplaces.treg.source = {
        source = "directory";
        path = "${marketplace}";
      };
    };
}
