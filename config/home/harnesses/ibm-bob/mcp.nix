{
  config,
  lib,
  pkgs,
  ...
}: let
  mcp = config.programs.mcp;
  ## Bob's mcp.json schema uses "streamable-http" for remote HTTP servers
  ## (alongside "stdio" and "sse") and rejects null fields.
  toBob = _: server: let
    clean = lib.filterAttrs (_: v: v != null) server;
    serverType = clean.type or null;
  in
    clean
    // lib.optionalAttrs (serverType == "http") {type = "streamable-http";};
in {
  home.file.".bob/settings/mcp.json" = lib.mkIf mcp.enable {
    source = (pkgs.formats.json {}).generate "ibm-bob-mcp.json" {
      mcpServers = lib.mapAttrs toBob mcp.servers;
    };
  };
}
