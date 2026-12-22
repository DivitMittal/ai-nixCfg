{
  config,
  lib,
  pkgs,
  ai-nixCfg,
  ...
}: let
  inherit (lib) mkEnableOption mkIf mkOption types literalExpression;
  cfg = config.programs.dagu;

  yamlFormat = pkgs.formats.yaml {};
  ## Drop the `%YAML 1.1` / `---` header: Dagu reads `---` as a document
  ## separator and rejects a DAG whose first document is empty.
  toYaml = name: value:
    pkgs.runCommand name {} ''
      ${pkgs.gnused}/bin/sed '/^%YAML/,/^---$/d' ${yamlFormat.generate name value} > $out
    '';

  ## Dagu reads ~/.config/dagu whatever XDG_CONFIG_HOME says (unless DAGU_HOME
  ## is set or a legacy ~/.dagu exists), so files go there by home-relative path.
  configDir = ".config/dagu";
  dagsDir = "${config.home.homeDirectory}/${configDir}/dags";
  logFile = "${config.home.homeDirectory}/Library/Logs/dagu.log";

  hasDags = cfg.dags != {};
  beforeService = lib.optional pkgs.stdenv.hostPlatform.isDarwin "setupLaunchAgents";

  defaultSettings =
    {
      host = "127.0.0.1";
      port = 8080;
      ## No example DAGs or base.yaml written on first start.
      skip_examples = true;
      check_updates = false;
      ## Single host: the server and scheduler are enough.
      coordinator.enabled = false;
      paths.dags_dir = dagsDir;
    }
    ## Managed DAGs are symlinks into the Nix store, which Dagu skips unless
    ## told to follow file symlinks out of the DAG directory.
    // lib.optionalAttrs hasDags {dag_discovery.symlinks = true;};

  settings = lib.recursiveUpdate defaultSettings cfg.settings;
  configFile = toYaml "dagu-config.yaml" settings;

  dagFile = name: value:
    if builtins.isAttrs value && !lib.isDerivation value
    then toYaml "${name}.yaml" value
    else value;

  startAll = "${lib.getExe cfg.package} start-all --config ${configFile}";

  ## launchd has no EnvironmentFile, so a wrapper reads it before exec.
  launchdWrapper = pkgs.writeShellScript "dagu-start-all" ''
    ${lib.optionalString (cfg.environmentFile != null) ''
      if [ -r ${lib.escapeShellArg cfg.environmentFile} ]; then
        set -a
        . ${lib.escapeShellArg cfg.environmentFile}
        set +a
      fi
    ''}
    exec ${startAll}
  '';
in {
  options.programs.dagu = {
    enable = mkEnableOption "Dagu, a declarative YAML workflow engine";

    package = mkOption {
      type = types.nullOr types.package;
      default = ai-nixCfg.packages.${pkgs.stdenvNoCC.hostPlatform.system}.dagu or null;
      defaultText = literalExpression ''
        ai-nixCfg.packages.''${pkgs.stdenvNoCC.hostPlatform.system}.dagu
      '';
      description = "Package providing the {command}`dagu` executable.";
    };

    settings = mkOption {
      inherit (yamlFormat) type;
      default = {};
      example = literalExpression ''
        {
          port = 8090;
          tz = "Asia/Kolkata";
          permissions.write_dags = false;
        }
      '';
      description = ''
        Settings written to {file}`~/.config/dagu/config.yaml`, merged over
        this module's defaults (bind to 127.0.0.1:8080, no example DAGs, no
        update checks, coordinator off). See {command}`dagu schema config`
        for every key.
      '';
    };

    dags = mkOption {
      type = types.attrsOf (types.either types.path yamlFormat.type);
      default = {};
      example = literalExpression ''
        {
          nightly-backup = ./dags/nightly-backup.yaml;
          hello = {
            schedule = "0 9 * * *";
            steps = [{command = "echo hello";}];
          };
        }
      '';
      description = ''
        DAG definitions linked into {file}`~/.config/dagu/dags` as
        {file}`<name>.yaml`, from a file or an attribute set rendered as YAML.
        They are read-only; DAGs made in the UI or over MCP sit beside them
        until they are moved here.
      '';
    };

    environmentFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/run/agenix/dagu-env";
      description = ''
        Runtime file of `KEY=value` lines loaded into the service's
        environment, for DAG `secrets` with `provider: env` or variables
        listed in `settings.env_passthrough`. It may be missing. Keep it out
        of the Nix store.
      '';
    };

    service = {
      enable = mkOption {
        type = types.bool;
        default = false;
        description = ''
          Whether to run {command}`dagu start-all` (web UI, API, MCP and
          scheduler) as a background user service: a launchd agent on Darwin,
          a systemd user unit on Linux.
        '';
      };

      wantedBy = mkOption {
        type = types.listOf types.str;
        default = ["default.target"];
        description = "Systemd user targets that start the Dagu service.";
      };
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.package != null || !cfg.service.enable;
        message = "programs.dagu.service.enable requires programs.dagu.package to be non-null.";
      }
    ];

    home = {
      packages = mkIf (cfg.package != null) [cfg.package];

      file =
        {"${configDir}/config.yaml".source = configFile;}
        // lib.mapAttrs' (name: value:
          lib.nameValuePair "${configDir}/dags/${name}.yaml" {source = dagFile name value;})
        cfg.dags;

      ## The DAG and log dirs must exist before the launchd agent is (re)loaded.
      activation.daguDirs = lib.hm.dag.entryBetween beforeService ["linkGeneration"] ''
        ${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg dagsDir}
        ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg (builtins.dirOf logFile)}''}
      '';
    };

    systemd.user.services.dagu = mkIf (cfg.service.enable && pkgs.stdenv.hostPlatform.isLinux) {
      Unit = {
        Description = "Dagu workflow engine";
        After = ["network-online.target"];
        Wants = ["network-online.target"];
      };
      Service =
        {
          ExecStart = startAll;
          Restart = "on-failure";
        }
        // lib.optionalAttrs (cfg.environmentFile != null) {
          # "-": a missing file is not an error, as in the launchd wrapper.
          EnvironmentFile = "-${cfg.environmentFile}";
        };
      Install.WantedBy = cfg.service.wantedBy;
    };

    launchd.agents.dagu = mkIf (cfg.service.enable && pkgs.stdenv.hostPlatform.isDarwin) {
      enable = true;
      config = {
        ProgramArguments = ["${launchdWrapper}"];
        RunAtLoad = true;
        KeepAlive = true;
        ProcessType = "Background";
        StandardOutPath = logFile;
        StandardErrorPath = logFile;
      };
    };
  };
}
