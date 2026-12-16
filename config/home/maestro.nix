{pkgs, ...}: {
  # Maestro (https://github.com/mobile-dev-inc/maestro): mobile/web UI test
  # automation. Complements artemis: artemis drives Android devices through an
  # agent, maestro runs declarative YAML flows on Android/iOS. Like artemis it
  # expects devices to be reachable via adb (or an iOS simulator) already.
  home.packages = [pkgs.maestro];

  home.sessionVariables.MAESTRO_CLI_NO_ANALYTICS = "1";

  # Maestro ships its own MCP server as the `maestro mcp` subcommand.
  programs.mcp.servers.maestro = {
    type = "stdio";
    command = "${pkgs.maestro}/bin/maestro";
    args = ["mcp"];
    env = {
      MAESTRO_CLI_NO_ANALYTICS = "1";
    };
  };
}
