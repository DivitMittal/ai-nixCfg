{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.cliproxyapi;
  baseUrl = cfg.endpoint;
  apiKeyEnv = "CLIPROXY_API_KEY";
  keyFile = cfg.clientApiKeyFile;
  ## With a runtime key file nothing secret is rendered: Pi runs `!command`
  ## values, ZeroClaw aliases the shell variable at launch.
  piApiKey =
    if keyFile != null
    then "!cat ${lib.escapeShellArg keyFile}"
    else cfg.clientApiKey;
  defaultModel = "gpt-5.6-sol";

  piModels = (pkgs.formats.json {}).generate "pi-models.json" {
    providers.cliproxy = {
      baseUrl = "${baseUrl}/v1";
      api = "openai-completions";
      apiKey = piApiKey;
      models = map (id: {inherit id;}) [
        defaultModel
        "gpt-6-astra"
        "claude-sonnet-4-6"
        "gemini-3-flash"
      ];
    };
  };
in {
  ## Harnesses with a named proxy provider. Nothing here touches global
  ## OPENAI_*/ANTHROPIC_* variables; Cursor and Antigravity have no override.
  config = lib.mkMerge [
    (lib.mkIf (cfg.enable && cfg.clients.openai) {
      ## pi-rust shares ~/.pi/agent/models.json with the TypeScript Pi.
      programs.pi.coding-agent.models = piModels;

      xdg.configFile."zerostack/config.toml".source = (pkgs.formats.toml {}).generate "zerostack-config.toml" {
        provider = "cliproxy";
        model = defaultModel;
        custom_providers.cliproxy = {
          provider_type = "openai";
          base_url = "${baseUrl}/v1";
          api_key_env = apiKeyEnv;
          api_style = "completions";
        };
      };

      programs.zeroclaw = {
        environmentAliases.ZEROCLAW_providers__models__custom__cliproxy__api_key = apiKeyEnv;
        settings = {
          providers.models.custom.cliproxy = {
            uri = "${baseUrl}/v1";
            model = defaultModel;
            native_tools = true;
          };
          agents.assistant.model_provider = "custom.cliproxy";
        };
      };
    })

    ## Only the Antigravity-owned Claude IDs serve /v1/messages; the proxy's
    ## Copilot-owned ones (including every Haiku) return 400/503, so each tier
    ## has to be pinned or Claude Code's background calls fail.
    (lib.mkIf (cfg.enable && cfg.clients.claudeCode) {
      programs.cliproxyapi.claudeModels = {
        ANTHROPIC_DEFAULT_OPUS_MODEL = "claude-opus-4-6-thinking";
        ANTHROPIC_DEFAULT_SONNET_MODEL = "claude-sonnet-4-6";
        ANTHROPIC_DEFAULT_HAIKU_MODEL = "claude-sonnet-4-6";
      };
    })
  ];
}
