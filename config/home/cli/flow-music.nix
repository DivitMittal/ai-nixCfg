## flow-music-mcp: Google Flow Music (Lyria) MCP server (songs, stems, playlists).
##
## Kept out of the always-on context on purpose, same as gflow-cli:
## - Binary (`flow-music-mcp`) is on PATH everywhere; it costs no tokens.
##   FLOW_MUSIC_MCP_CHROME defaults to nixpkgs Chrome/Chromium (override with
##   `--chrome` or `FLOW_MUSIC_MCP_CHROME`).
## - The MCP server is NOT in the shared programs.mcp set: it exposes 18 tools
##   that spend your Google Flow Music credits and drives a persistent Chrome
##   profile over CDP. Register it per client/project when wanted:
##     claude mcp add flow-music -- flow-music-mcp serve
##
## One-time auth (opens a visible Chrome window): `flow-music-mcp login`
## (then `flow-music-mcp status` / `flow-music-mcp doctor`).
{
  pkgs,
  ai-nixCfg,
  ...
}: let
  customPkgs = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system};
in {
  home.packages = [customPkgs.flow-music-mcp];
}
