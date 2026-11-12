{
  config,
  lib,
  pkgs,
  ai-nixCfg,
  ...
}: let
  inherit (lib) mkEnableOption mkIf mkOption types literalExpression;
  cfg = config.programs.cliproxyapi;

  yamlFormat = pkgs.formats.yaml {};
  configMerger = pkgs.python3.withPackages (ps: [ps.pyyaml]);

  # Auth tokens and OAuth credentials live under a separate XDG subdir so that
  # they can survive config-file regeneration, be marked mutable, and never be
  # written into the Nix store.
  defaultAuthDir = "${config.xdg.configHome}/cliproxyapi/auth";
  defaultDataDir = "${config.xdg.dataHome}/cliproxyapi";
  defaultConfigDir = "${config.xdg.configHome}/cliproxyapi";

  configPath = "${defaultConfigDir}/config.yaml";
  staticSettings = yamlFormat.generate "cliproxyapi-config" cfg.settings;
  hasSettings = cfg.settings != {};

  # Config and dirs must exist before the launchd agent is (re)loaded.
  beforeService = lib.optional pkgs.stdenv.isDarwin "setupLaunchAgents";

  port = cfg.settings.port or 8317;
  apiKeys = cfg.settings.api-keys or [];
  localApiKey = lib.findFirst (key: builtins.isString key && key != "") "" apiKeys;
  isRemote = cfg.remote.url != null;
  apiKey = cfg.clientApiKey;
  keyFile = cfg.remote.apiKeyFile;
  hasKeyFile = isRemote && keyFile != null;
  # Read at shell startup so the key never enters the Nix store.
  keyExports = vars:
    lib.concatMapStrings (var: ''
      if [ -r ${lib.escapeShellArg keyFile} ]; then
        export ${var}="$(< ${lib.escapeShellArg keyFile})"
      fi
    '')
    vars;
  fishKeyExports = vars:
    lib.concatMapStrings (var: ''
      if test -r ${lib.escapeShellArg keyFile}
        set -gx ${var} (cat ${lib.escapeShellArg keyFile})
      end
    '')
    vars;
  ## A dedicated name: generic OPENAI_*/ANTHROPIC_* vars would hijack every
  ## tool's default backend. Harnesses opt in by naming this variable.
  keyEnv = "CLIPROXY_API_KEY";
  anyClient = cfg.clients.claudeCode || cfg.clients.openai || cfg.clients.codex;
  keyVars = lib.optional anyClient keyEnv;
  keyCmd =
    if hasKeyFile
    then "$(< ${lib.escapeShellArg keyFile})"
    else lib.escapeShellArg apiKey;

  claudeProxy = pkgs.writeShellScriptBin "claude-proxy" ''
    ## Claude Code through CLIProxyAPI for this run only. Plain `claude` keeps
    ## its own login, so nothing breaks when the proxy is down.
    export ANTHROPIC_BASE_URL=${lib.escapeShellArg proxyBaseUrl}
    export ANTHROPIC_AUTH_TOKEN="${keyCmd}"
    ${lib.concatLines (lib.mapAttrsToList (n: v: "export ${n}=${lib.escapeShellArg v}") cfg.claudeModels)}
    exec claude "$@"
  '';
  proxyBaseUrl = cfg.endpoint;

  mutableConfigMerger = ''
    ${configMerger}/bin/python - ${lib.escapeShellArg configPath} ${lib.escapeShellArg staticSettings} <<'PY'
    import os
    import pathlib
    import sys
    import tempfile

    import yaml


    def read_yaml(path: pathlib.Path) -> dict:
        if not path.exists():
            return {}
        content = path.read_text()
        if not content.strip():
            return {}
        data = yaml.safe_load(content)
        if not isinstance(data, dict):
            raise ValueError(f"Expected a YAML mapping in {path}; refusing to overwrite it")
        return data


    def is_named_list(value) -> bool:
        return isinstance(value, list) and all(
            isinstance(item, dict) and "name" in item for item in value
        )


    def merge_named(dynamic: list, static: list) -> list:
        # Provider lists (openai-compatibility, ...) are keyed by name so that
        # runtime-only fields like api-key-entries survive re-activation.
        by_name = {item["name"]: item for item in dynamic}
        return [merge(by_name.get(item["name"], {}), item) for item in static] + [
            item for item in dynamic if item["name"] not in {i["name"] for i in static}
        ]


    def merge(dynamic: dict, static: dict) -> dict:
        result = dict(dynamic)
        for key, value in static.items():
            if isinstance(value, dict) and isinstance(result.get(key), dict):
                result[key] = merge(result[key], value)
            elif is_named_list(value) and is_named_list(result.get(key)):
                result[key] = merge_named(result[key], value)
            else:
                result[key] = value
        return result


    config_path = pathlib.Path(sys.argv[1])
    static_path = pathlib.Path(sys.argv[2])

    config_path.parent.mkdir(parents=True, exist_ok=True)
    dynamic = read_yaml(config_path)
    static = read_yaml(static_path)

    # Replace atomically so activation cannot truncate credentials on failure.
    # NamedTemporaryFile also gives the resulting config owner-only permissions.
    with tempfile.NamedTemporaryFile(mode="w", dir=config_path.parent, delete=False) as output:
        temporary_path = pathlib.Path(output.name)
        try:
            output.write(yaml.safe_dump(merge(dynamic, static), sort_keys=False))
            output.flush()
            os.fsync(output.fileno())
            os.replace(temporary_path, config_path)
        finally:
            temporary_path.unlink(missing_ok=True)
    PY
  '';
in {
  options.programs.cliproxyapi = {
    enable = mkEnableOption "CLIProxyAPI(Plus) local proxy";

    package = mkOption {
      type = types.nullOr types.package;
      default = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system}.cliproxyapi-plus or null;
      defaultText = literalExpression ''
        `ai-nixCfg.packages.\${pkgs.stdenvNoCC.hostPlatform.system}.cliproxyapi-plus`
      '';
      description = ''
        Package providing the {command}`cli-proxy-api-plus` executable. Defaults
        to the Nix-packaged upstream build; override to pin a specific release.
      '';
    };

    mutableUserSettings = mkOption {
      type = types.bool;
      default = true;
      example = false;
      description = ''
        Whether CLIProxyAPI can mutate its configuration at runtime.

        When enabled (default), Home Manager deep-merges declarative settings
        into a real mutable {file}`config.yaml` during activation. This lets
        runtime state — dashboard-injected provider entries, OAuth model alias
        edits, secret rotations — remain mutable and unmanaged by Nix.

        When disabled, the entire config file is replaced by a Nix-store
        symlink, so any runtime edits are wiped on activation.
      '';
    };

    remote = {
      url = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "http://192.168.2.8:8317";
        description = ''
          Base URL of a shared CLIProxyAPI on another host. When set, clients
          point there instead of a local instance and the local service is off
          by default. The binary stays installed for on-demand use.
        '';
      };
      apiKey = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "cliproxyapi-lan";
        description = ''
          Client key accepted by the remote proxy (its `access.api-keys`).
          It is copied into the Nix store; prefer {option}`apiKeyFile`.
        '';
      };
      apiKeyFile = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = literalExpression "config.age.secrets.cliproxyapi-client.path";
        description = ''
          Runtime path of a file holding the client key (e.g. an agenix
          secret). Clients read it at startup, so the key stays out of the
          Nix store. Takes precedence over {option}`apiKey`.
        '';
      };
    };

    service.enable = mkOption {
      type = types.bool;
      default = !isRemote;
      defaultText = literalExpression "config.programs.cliproxyapi.remote.url == null";
      description = ''
        Whether to run the proxy as a background user service (launchd agent on
        Darwin, systemd user unit on Linux). Clients wired up through
        {option}`programs.cliproxyapi.clients` need this running.
      '';
    };

    clients = {
      claudeCode = mkEnableOption ''
        a `claude-proxy` wrapper that runs Claude Code against the proxy.
        Plain `claude` and its settings are left untouched'';
      openai = mkEnableOption ''
        exporting the proxy key as `CLIPROXY_API_KEY` for harnesses that define
        their own `cliproxy` provider (jcode, Pi, ZeroClaw, ...). No
        `OPENAI_*` variables are set, so default backends stay intact'';
      codex = mkEnableOption ''
        a `cliproxy` model provider and `proxy` profile in Codex's config.
        Plain `codex` keeps its own login; use `codex -p proxy`'';
    };

    claudeModels = mkOption {
      type = types.attrsOf types.str;
      default = {};
      example = {ANTHROPIC_DEFAULT_SONNET_MODEL = "claude-sonnet-4-6";};
      description = "Extra environment variables `claude-proxy` exports (model tier pins).";
    };

    codexModel = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Model the Codex `proxy` profile selects.";
    };

    endpoint = mkOption {
      type = types.str;
      readOnly = true;
      default =
        if isRemote
        then lib.removeSuffix "/" cfg.remote.url
        else "http://127.0.0.1:${toString port}";
      defaultText = literalExpression ''remote.url, or "http://127.0.0.1:<port>"'';
      description = "Base URL clients use (remote proxy if set, else the local one).";
    };

    clientApiKey = mkOption {
      type = types.str;
      readOnly = true;
      default =
        if isRemote
        then
          (
            if cfg.remote.apiKeyFile != null || cfg.remote.apiKey == null
            then ""
            else cfg.remote.apiKey
          )
        else localApiKey;
      defaultText = literalExpression "remote.apiKey, or the first settings.api-keys entry";
      description = ''
        API key clients send to {option}`programs.cliproxyapi.endpoint`.
        Empty when {option}`remote.apiKeyFile` is set; clients then read
        `OPENAI_API_KEY` / `ANTHROPIC_AUTH_TOKEN` exported from that file.
      '';
    };

    clientApiKeyFile = mkOption {
      type = types.nullOr types.str;
      readOnly = true;
      default =
        if isRemote
        then cfg.remote.apiKeyFile
        else null;
      defaultText = literalExpression "remote.apiKeyFile when remote.url is set";
      description = "Runtime key file clients read, if any.";
    };

    settings = mkOption {
      type = types.attrsOf types.anything;
      default = {};
      example = literalExpression ''
        {
          port = 8317;
          auth-dir = "\${config.xdg.configHome}/cliproxyapi/auth";
          api-keys = ["my-static-key"];
          openai-compatibility = [
            {
              name = "openrouter";
              base-url = "https://openrouter.ai/api/v1";
              api-key-entries = [{api-key = "sk-or-v1-...";}];
              models = [{name = "moonshotai/kimi-k2:free"; alias = "kimi-k2";}];
            }
          ];
        }
      '';
      description = ''
        Declarative CLIProxyAPI(Plus) settings written to {file}`config.yaml`.

        In mutable mode these settings are deep-merged into the existing file;
        runtime-managed fields (OAuth account state, dashboard-injected
        entries, secret rotations) are preserved. In immutable mode the entire
        file is replaced.
      '';
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.package != null || !cfg.service.enable;
        message = "programs.cliproxyapi.service.enable requires programs.cliproxyapi.package to be non-null.";
      }
      {
        assertion = isRemote || cfg.service.enable || !anyClient;
        message = "programs.cliproxyapi.clients.* point at the local proxy, which needs programs.cliproxyapi.service.enable.";
      }
      {
        assertion = !anyClient || apiKey != "" || hasKeyFile;
        message =
          if isRemote
          then "programs.cliproxyapi.clients requires programs.cliproxyapi.remote.apiKey or remote.apiKeyFile."
          else "programs.cliproxyapi.clients requires a non-empty string in programs.cliproxyapi.settings.api-keys.";
      }
    ];

    # Upstream binds every interface by default, and the api-keys shipped here
    # are public, so anyone on the LAN could spend the OAuth accounts.
    programs.cliproxyapi.settings.host = lib.mkDefault "127.0.0.1";

    home.packages =
      lib.optional cfg.clients.claudeCode claudeProxy
      ++ lib.optional (cfg.package != null) cfg.package
      ++ lib.optional (cfg.package != null && !cfg.service.enable) (
        pkgs.writeShellScriptBin "cliproxyapi-local" ''
          exec ${lib.getExe cfg.package} -config ${lib.escapeShellArg configPath} "$@"
        ''
      );

    home.sessionVariables = mkIf (anyClient && !hasKeyFile) {${keyEnv} = apiKey;};

    programs.codex = mkIf cfg.clients.codex {
      settings.model_providers.cliproxy = {
        name = "CLIProxyAPI";
        base_url = "${proxyBaseUrl}/v1";
        env_key = keyEnv;
        wire_api = "responses";
      };
      profiles.proxy =
        {model_provider = "cliproxy";}
        // lib.optionalAttrs (cfg.codexModel != null) {model = cfg.codexModel;};
    };

    programs.bash.initExtra = mkIf (hasKeyFile && keyVars != []) (keyExports keyVars);
    programs.zsh.initContent = mkIf (hasKeyFile && keyVars != []) (keyExports keyVars);
    programs.fish.shellInit = mkIf (hasKeyFile && keyVars != []) (fishKeyExports keyVars);

    launchd.agents.cliproxyapi = mkIf (cfg.service.enable && pkgs.stdenv.isDarwin) {
      enable = true;
      config = {
        ProgramArguments = [(lib.getExe cfg.package) "-config" configPath];
        WorkingDirectory = defaultDataDir;
        RunAtLoad = true;
        KeepAlive = true;
        ProcessType = "Background";
        StandardOutPath = "${config.home.homeDirectory}/Library/Logs/cliproxyapi.log";
        StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/cliproxyapi.log";
      };
    };

    systemd.user.services.cliproxyapi = mkIf (cfg.service.enable && pkgs.stdenv.isLinux) {
      Unit = {
        Description = "CLIProxyAPI(Plus) local proxy";
        After = ["network-online.target"];
        Wants = ["network-online.target"];
      };
      Service = {
        ExecStart = "${lib.getExe cfg.package} -config ${lib.escapeShellArg configPath}";
        WorkingDirectory = defaultDataDir;
        Restart = "on-failure";
      };
      Install.WantedBy = ["default.target"];
    };

    home.activation = lib.mkMerge [
      (mkIf (cfg.mutableUserSettings && hasSettings) {
        cliproxyapiSettingsActivation =
          lib.hm.dag.entryBetween beforeService ["linkGeneration"] mutableConfigMerger;
      })
      ## Make sure the auth dir exists so the binary can write to it on first run.
      {
        cliproxyapiDataDirs = lib.hm.dag.entryBetween beforeService ["linkGeneration"] ''
          ${pkgs.coreutils}/bin/mkdir -p -m 700 ${lib.escapeShellArg defaultAuthDir} ${lib.escapeShellArg defaultDataDir}
          ${lib.optionalString pkgs.stdenv.isDarwin ''${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg "${config.home.homeDirectory}/Library/Logs"}''}
        '';
      }
    ];

    xdg.configFile."cliproxyapi/config.yaml" = mkIf (!cfg.mutableUserSettings && hasSettings) {
      source = staticSettings;
    };
  };
}
