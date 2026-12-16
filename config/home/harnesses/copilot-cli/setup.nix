{
  config,
  lib,
  pkgs,
  ...
}: {
  programs.github-copilot-cli = {
    enable = false;
    # Wrap the CLI to auto-enable GitHub MCP tools and show the banner.
    # --disable-client-telemetry is per invocation; Copilot does not save it.
    package = pkgs.writeShellScriptBin "copilot" ''
      exec ${pkgs.github-copilot-cli}/bin/copilot \
        ${lib.optionalString config.aiCoding.optOutDataCollection "--disable-client-telemetry"} \
        --enable-all-github-mcp-tools --banner "$@"
    '';
  };
}
