## DuetForge: Rust engine for Claude Duet (CLI, local HTTP/SSE/Responses API,
## idempotent SQLite job ledger, CDP browser bridge, and stdio MCP server).
##
## Kept out of the always-on context on purpose, same as flow-music-mcp:
## - Binaries (`duetforge`, `duetforge-cli`) are on PATH everywhere; they cost
##   no tokens. State lives under `$XDG_STATE_HOME/duetforge` (`DUETFORGE_HOME`).
## - Port defaults to 8788 here so `duetforge serve` does not collide with
##   Headroom (`HEADROOM_PORT = 8787`).
## - The MCP server is NOT in the shared `programs.mcp.servers` set: it exposes
##   24 tools and drives a personal Claude Duet account over CDP. Opt in per
##   client/project when wanted:
##     claude mcp add duetforge -- duetforge mcp
##   Or set `programs.duetforge.mcp.enable = true` to register it globally.
## - The background HTTP server stays off by default (`service.enable = false`).
##
## One-time auth (opens a dedicated browser window):
##   duetforge setup && duetforge login
## Then run `duetforge serve` (or `--api-product` for `/v1/responses`) or
## `duetforge mcp`.
{
  programs.duetforge = {
    enable = true;
    # Avoid colliding with Headroom (HEADROOM_PORT = 8787).
    port = 8788;
  };
}
