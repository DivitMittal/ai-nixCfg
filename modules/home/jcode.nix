# Declarative Jcode settings merged at activation.
#
# Non-secret settings (provider config, models, UI prefs) are declared here.
# API keys live in per-provider env files in Jcode's config dir, never in git.
{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkOption types literalExpression;
  cfg = config.programs.jcode;
  tomlFormat = pkgs.formats.toml {};
  python = pkgs.python3.withPackages (ps: [ps.tomlkit]);
  jcodeHome = config.home.sessionVariables.JCODE_HOME or "${config.home.homeDirectory}/.jcode";

  ## Where Jcode looks for provider `env_file`s.
  configDir =
    if pkgs.stdenv.isDarwin
    then "${config.home.homeDirectory}/Library/Application Support/jcode"
    else "${config.xdg.configHome}/jcode";

  providerType = types.submodule ({name, ...}: {
    freeformType = tomlFormat.type;
    options = {
      baseUrl = mkOption {
        type = types.str;
        example = "https://api.example.com/v1";
        description = "OpenAI-compatible base URL, including `/v1`.";
      };
      apiKeyEnv = mkOption {
        type = types.str;
        default = "JCODE_PROVIDER_${lib.toUpper (lib.replaceStrings ["-"] ["_"] name)}_API_KEY";
        defaultText = literalExpression ''"JCODE_PROVIDER_<NAME>_API_KEY"'';
        description = "Variable holding the key, read from the env file or the environment.";
      };
      envFile = mkOption {
        type = types.str;
        default = "provider-${name}.env";
        description = ''
          Env file name under Jcode's config dir. Activation creates an empty
          placeholder (mode 600) only when it is missing; existing keys are
          never touched.
        '';
      };
      defaultModel = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Model selected when switching to this provider.";
      };
      models = mkOption {
        type = types.listOf (types.either types.str tomlFormat.type);
        default = [];
        example = literalExpression ''["gpt-5.6-sol" {id = "big"; context_window = 1000000;}]'';
        description = "Pinned models. Strings are shorthand for `{ id = ...; }`.";
      };
      modelCatalog = mkOption {
        type = types.bool;
        default = true;
        description = "Discover more models from the provider's `/models` endpoint.";
      };
    };
  });

  renderProvider = _: p:
    {
      type = "openai-compatible";
      base_url = p.baseUrl;
      auth = "bearer";
      api_key_env = p.apiKeyEnv;
      env_file = p.envFile;
      requires_api_key = true;
      model_catalog = p.modelCatalog;
    }
    // lib.optionalAttrs (p.defaultModel != null) {default_model = p.defaultModel;}
    // lib.optionalAttrs (p.models != []) {
      models = map (m:
        if builtins.isString m
        then {id = m;}
        else m)
      p.models;
    }
    // removeAttrs p ["baseUrl" "apiKeyEnv" "envFile" "defaultModel" "models" "modelCatalog" "_module"];

  mergedSettings =
    lib.recursiveUpdate cfg.settings
    (lib.optionalAttrs (cfg.providers != {}) {providers = lib.mapAttrs renderProvider cfg.providers;});
  settingsFile = tomlFormat.generate "jcode-settings.toml" mergedSettings;
in {
  imports = [
    (lib.mkRemovedOptionModule ["programs" "jcode" "providerSettings"] ''
      Use programs.jcode.providers.<name> instead. Keys go in the provider's
      env file under Jcode's config dir.
    '')
  ];

  options.programs.jcode = {
    enable = lib.mkEnableOption "Jcode coding assistant";

    package = mkOption {
      type = types.package;
      description = "The jcode package to use.";
    };

    settings = mkOption {
      inherit (tomlFormat) type;
      default = {};
      description = ''
        Non-secret Jcode settings merged into config.toml at activation
        (under JCODE_HOME, or ~/.jcode when that is unset).
        Declared values take precedence over local settings on each activation.
        Undeclared settings remain writable and are preserved.
      '';
    };

    manageProviders = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Whether Nix owns the complete providers table. When enabled, activation
        removes undeclared profiles and fields (including pinned/default models).
        Other settings remain writable. Provider key env files are never removed
        or overwritten.
      '';
    };

    providers = mkOption {
      type = types.attrsOf providerType;
      default = {};
      example = literalExpression ''
        {
          cliproxy = {
            baseUrl = "http://192.168.2.8:8317/v1";
            defaultModel = "gpt-5.6-sol";
          };
        }
      '';
      description = ''
        Named OpenAI-compatible provider profiles, rendered to
        `[providers.<name>]` (select with `--provider-profile <name>` or
        `/model`). Secrets never enter the Nix store: put
        `<apiKeyEnv>=<key>` in the provider's env file.
      '';
    };

    configDir = mkOption {
      type = types.str;
      readOnly = true;
      default = configDir;
      description = "Jcode's config dir, where provider env files live.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [cfg.package];

    ## Create missing env-file placeholders. Existing files are left alone, so
    ## keys added by hand or by `jcode login` survive every activation.
    home.activation.jcodeProviderEnvFiles = lib.mkIf (cfg.providers != {}) (lib.hm.dag.entryAfter ["writeBoundary"] ''
      run ${pkgs.coreutils}/bin/mkdir -p -m 700 ${lib.escapeShellArg configDir}
      ${lib.concatStrings (lib.mapAttrsToList (name: p: let
          file = "${configDir}/${p.envFile}";
        in ''
          if [ ! -e ${lib.escapeShellArg file} ]; then
            run ${pkgs.coreutils}/bin/install -m 600 /dev/null ${lib.escapeShellArg file}
            echo "jcode: add ${p.apiKeyEnv}=<key> to ${file} for provider ${name}"
          fi
        '')
        cfg.providers)}
    '');

    # Merge declarative settings into config.toml without freezing writable state.
    home.activation.applyJcodeSettings = lib.mkIf (mergedSettings != {} || cfg.manageProviders) (lib.hm.dag.entryAfter ["writeBoundary"] ''
      run ${lib.getExe python} ${./jcode/merge-settings.py} ${settingsFile} \
        ${lib.escapeShellArg "${jcodeHome}/config.toml"} ${lib.optionalString cfg.manageProviders "--manage-providers"}
    '');
  };
}
