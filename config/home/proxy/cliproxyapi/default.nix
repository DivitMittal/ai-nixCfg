{
  config,
  inputs,
  lib,
  options,
  ...
}: let
  clientKey = inputs.infra-nixCfg-secrets + "/secrets/homelab/cliproxyapi-client.age";
  hasClientKey = options ? age.secrets && inputs ? infra-nixCfg-secrets && builtins.pathExists clientKey;
in {
  config = lib.mkMerge [
    (lib.optionalAttrs hasClientKey {age.secrets.cliproxyapi-client.file = clientKey;})
    {
      programs.cliproxyapi = {
        enable = true;
        mutableUserSettings = true;

        ## T3 runs the one LAN-wide proxy (infra-nixCfg hosts/nixos/T3/cliproxyapi.nix)
        ## and owns every OAuth account and provider key. Clients on all hosts
        ## point there; a second local instance would have no accounts and only
        ## hide the real one. The binary and settings below stay for on-demand
        ## local runs (`cli-proxy-api-plus -config ~/.config/cliproxyapi/config.yaml`).
        remote = {
          url = "http://192.168.2.8:8317";
          ## T3's access.api-keys entry, decrypted by agenix at runtime (see below).
          apiKeyFile = lib.mkIf hasClientKey config.age.secrets.cliproxyapi-client.path;
        };

        ## Without the private secrets input there is no key to send.
        clients.openai = hasClientKey;
        clients.claudeCode = hasClientKey; # `claude-proxy` wrapper only
        clients.codex = hasClientKey; # `codex -p proxy` only
        codexModel = "gpt-5.6-sol";

        settings = {
          port = 8317;
          debug = false;
          logging-to-file = false;
          request-log = false;
          usage-statistics-enabled = true;
          auth-dir = "${config.xdg.configHome}/cliproxyapi/auth";
          api-keys = ["cliproxyapi-local"];

          # Rotate across OAuth accounts and fall back to other projects/preview
          # models on quota errors, so multi-account setups need no intervention.
          quota-exceeded = {
            switch-project = true;
            switch-preview-model = true;
          };
          routing = {
            strategy = "round-robin";
            session-affinity = false;
            session-affinity-ttl = "1h";
          };
        };
      };
    }
  ];
}
