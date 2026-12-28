{
  lib,
  runCommand,
  sources,
}: let
  source = sources.treg-skills;
  version = lib.removePrefix "v" source.version;
in
  # Upstream's release tag is a Claude Code marketplace (`treg`) rooted at
  # `.claude-plugin/marketplace.json`, referencing `./plugins/treg` (the core
  # treg skill + hosted MCP server at https://treg.to/mcp/) and
  # `./plugins/workflows/*`. Keep only those directories out of the full repo.
  runCommand "treg-skills-${version}" {
    passthru = {inherit version;};
    meta = {
      description = "treg agent skills and MCP plugin as a Claude Code marketplace";
      homepage = "https://treg.to";
      # Apache-2.0 with hosted-service restriction (Additional Terms).
      license = lib.licenses.unfreeRedistributable;
      platforms = lib.platforms.all;
    };
  } ''
    mkdir -p $out/plugins
    cp -r ${source.src}/.claude-plugin $out/
    cp -r ${source.src}/plugins/treg $out/plugins/
    cp -r ${source.src}/plugins/workflows $out/plugins/
    chmod -R u+w $out
  ''
