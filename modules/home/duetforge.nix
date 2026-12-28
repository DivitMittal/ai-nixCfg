{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf mkOption types literalExpression;
  cfg = config.programs.duetforge;

  beforeService = lib.optional pkgs.stdenv.hostPlatform.isDarwin "setupLaunchAgents";

  environment =
    {
      DUETFORGE_HOME = cfg.homeDir;
      DUETFORGE_PORT = toString cfg.port;
      DUETFORGE_MODE = cfg.mode;
      DUETFORGE_PROVIDER = cfg.provider;
    }
    // lib.optionalAttrs (cfg.duetCap != null) {
      DUETFORGE_DUET_CAP = toString cfg.duetCap;
    }
    // lib.optionalAttrs (cfg.apiBase != null) {
      DUETFORGE_API_BASE = cfg.apiBase;
    }
    // lib.optionalAttrs (cfg.browserAttach != null) {
      DUETFORGE_BROWSER_ATTACH = cfg.browserAttach;
    }
    // lib.optionalAttrs (cfg.logLevel != null) {
      DUET_LOG_LEVEL = cfg.logLevel;
    };

  serveArgs =
    ["serve"]
    ++ lib.optional cfg.service.apiProduct "--api-product"
    ++ cfg.service.extraArgs;

  mcpArgs =
    ["mcp"]
    ++ lib.optional cfg.mcp.compat "--compat";
in {
  options.programs.duetforge = {
    enable = mkEnableOption "DuetForge engine for Claude Duet (CLI, local HTTP/SSE/Responses API, CDP bridge, MCP stdio server)";

    package = mkOption {
      type = types.nullOr types.package;
      default = null;
      defaultText = literalExpression "ai-nixCfg.packages.\${pkgs.stdenvNoCC.hostPlatform.system}.duetforge";
      description = ''
        Package providing the {command}`duetforge` and {command}`duetforge-cli`
        executables. Set to `null` if managed outside Home Manager.
      '';
    };

    homeDir = mkOption {
      type = types.str;
      default = "${config.xdg.stateHome}/duetforge";
      defaultText = literalExpression ''"\${config.xdg.stateHome}/duetforge"'';
      description = ''
        Private state directory exported as {env}`DUETFORGE_HOME`.

        Stores `ledger.sqlite`, `owner_key`, `session.json`, `browser.toml`,
        and `browser-profile/`. DuetForge enforces `0700` permissions on this
        directory.
      '';
    };

    port = mkOption {
      type = types.port;
      default = 8787;
      description = "Loopback HTTP port exported as {env}`DUETFORGE_PORT`.";
    };

    mode = mkOption {
      type = types.enum ["browser" "api"];
      default = "browser";
      description = ''
        Transport mode exported as {env}`DUETFORGE_MODE`:
        `browser` (CDP via Chromium/Chrome/Opera) or `api` (internal HTTP).
      '';
    };

    provider = mkOption {
      type = types.enum ["duetomation" "musemation"];
      default = "duetomation";
      description = "Browser mode provider exported as {env}`DUETFORGE_PROVIDER`.";
    };

    duetCap = mkOption {
      type = types.nullOr types.ints.positive;
      default = null;
      example = 20;
      description = "Optional local cap of assignments per 5h window per account ({env}`DUETFORGE_DUET_CAP`).";
    };

    apiBase = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "https://claude.ai";
      description = "Optional internal API base URL for `api` mode ({env}`DUETFORGE_API_BASE`).";
    };

    browserAttach = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "http://127.0.0.1:9222";
      description = ''
        Optional loopback CDP endpoint of an already-running dedicated browser
        ({env}`DUETFORGE_BROWSER_ATTACH`). Attaches instead of launching a new
        browser process.
      '';
    };

    logLevel = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "info";
      description = "Optional MCP log level exported as {env}`DUET_LOG_LEVEL`.";
    };

    endpoint = mkOption {
      type = types.str;
      readOnly = true;
      default = "http://127.0.0.1:${toString cfg.port}";
      defaultText = literalExpression ''"http://127.0.0.1:\${toString cfg.port}"'';
      description = "Loopback base URL for the local DuetForge HTTP server.";
    };

    mcp = {
      enable = mkEnableOption ''
        registering `duetforge mcp` in the shared `programs.mcp.servers` set.
        Off by default because it exposes 24 tools and drives a personal Claude
        Duet account; register per project/client instead when preferred'';

      compat = mkOption {
        type = types.bool;
        default = false;
        description = "Pass `--compat` to `duetforge mcp` for legacy client tool schemas.";
      };
    };

    service = {
      enable = mkEnableOption ''
        running `duetforge serve` as a background user service (launchd agent on
        Darwin, systemd user unit on Linux). Run `duetforge setup && duetforge login`
        before enabling'';

      apiProduct = mkOption {
        type = types.bool;
        default = false;
        description = "Pass `--api-product` to `duetforge serve` to expose OpenAI-compatible `/v1/responses` endpoints.";
      };

      extraArgs = mkOption {
        type = types.listOf types.str;
        default = [];
        example = ["--chat-wait" "45"];
        description = "Extra CLI arguments passed to `duetforge serve`.";
      };
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.package != null || !cfg.service.enable;
        message = "programs.duetforge.service.enable requires programs.duetforge.package to be non-null.";
      }
      {
        assertion = cfg.package != null || !cfg.mcp.enable;
        message = "programs.duetforge.mcp.enable requires programs.duetforge.package to be non-null.";
      }
    ];

    home.packages = mkIf (cfg.package != null) [cfg.package];

    home.sessionVariables = environment;

    programs.mcp.servers.duetforge = mkIf cfg.mcp.enable {
      type = "stdio";
      command = lib.getExe cfg.package;
      args = mcpArgs;
      env = environment;
    };

    home.activation.duetforgeHomeDir = mkIf cfg.service.enable (
      lib.hm.dag.entryBetween beforeService ["linkGeneration"] ''
        ${pkgs.coreutils}/bin/mkdir -p -m 700 ${lib.escapeShellArg cfg.homeDir}
        ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg "${config.home.homeDirectory}/Library/Logs"}''}
      ''
    );

    launchd.agents.duetforge = mkIf (cfg.service.enable && pkgs.stdenv.hostPlatform.isDarwin) {
      enable = true;
      config = {
        ProgramArguments = [(lib.getExe cfg.package)] ++ serveArgs;
        EnvironmentVariables = environment;
        WorkingDirectory = cfg.homeDir;
        RunAtLoad = true;
        KeepAlive = true;
        ProcessType = "Background";
        StandardOutPath = "${config.home.homeDirectory}/Library/Logs/duetforge.log";
        StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/duetforge.log";
      };
    };

    systemd.user.services.duetforge = mkIf (cfg.service.enable && pkgs.stdenv.hostPlatform.isLinux) {
      Unit = {
        Description = "DuetForge local HTTP/SSE engine for Claude Duet";
        After = ["network-online.target"];
        Wants = ["network-online.target"];
      };
      Service = {
        ExecStart = "${lib.getExe cfg.package} ${lib.escapeShellArgs serveArgs}";
        Environment = lib.mapAttrsToList (name: value: "${name}=${value}") environment;
        WorkingDirectory = cfg.homeDir;
        Restart = "on-failure";
      };
      Install.WantedBy = ["default.target"];
    };
  };
}
