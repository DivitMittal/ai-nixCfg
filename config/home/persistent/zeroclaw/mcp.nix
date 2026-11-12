{
  config,
  lib,
  ...
}: let
  inherit (config.programs) mcp;
  selected = lib.filterAttrs (name: server: builtins.elem name ["deepwiki" "octocode" "exa"] && !(server.disabled or false)) mcp.servers;
  toServer = name: server:
    {
      inherit name;
      transport = server.type;
    }
    // (
      if server.type == "stdio"
      then {inherit (server) command args;}
      else {inherit (server) url;}
    );
in {
  programs.zeroclaw.settings = lib.mkIf (config.programs.zeroclaw.enable && mcp.enable) {
    mcp.servers = lib.mapAttrsToList toServer selected;
    mcp_bundles.research.servers = builtins.attrNames selected;
    agents.assistant.mcp_bundles = ["research"];
  };
}
