{
  config,
  lib,
  pkgs,
  ...
}: let
  mcp = config.programs.mcp;
  toKimi = _: server:
  ## Kimi's zod schema rejects null (e.g. enabled/url/command), so drop them.
    lib.filterAttrs (_: v: v != null) (removeAttrs server ["type"])
    // lib.optionalAttrs ((server.type or null) == "sse") {transport = "sse";};
in {
  home.file.".kimi-code/mcp.json" = lib.mkIf mcp.enable {
    source = (pkgs.formats.json {}).generate "kimi-mcp.json" {
      mcpServers = lib.mapAttrs toKimi mcp.servers;
    };
  };
}
