{
  lib,
  runCommand,
  sources,
}: let
  source = sources.gflow-cli;
  version = lib.removePrefix "v" source.version;
in
  # Upstream's release tag is itself a Claude Code marketplace (`gflow-cli`)
  # rooted at `.claude-plugin/marketplace.json`, with one plugin at
  # `./plugins/gflow` (gflow-cli + video-production skills, plus .mcp.json
  # launching `gflow mcp run`). Upstream's maintainer-only skills under
  # `skills/` are intentionally left out.
  runCommand "gflow-skills-${version}" {
    passthru = {inherit version;};
    meta = {
      description = "gflow-cli agent skills as a Claude Code marketplace (gflow-cli, video-production)";
      homepage = "https://github.com/ffroliva/gflow-cli";
      license = lib.licenses.mit;
      platforms = lib.platforms.all;
    };
  } ''
    mkdir -p $out
    cp -r ${source.src}/.claude-plugin ${source.src}/plugins $out/
    chmod -R u+w $out
  ''
