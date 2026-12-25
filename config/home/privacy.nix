## One switch for every tool this flake configures.
## Default is opted out: product telemetry, crash reports, usage metrics,
## and session-share uploads stay off. Model API calls are unchanged.
##
## Grok reads $GROK_HOME/managed_config.toml under its own config.toml, and
## the session variables outrank that file. Coding-data retention for a
## Grok login is the account row /privacy opens; this file cannot set it.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.aiCoding.optOutDataCollection;
  toml = pkgs.formats.toml {};
in {
  options.aiCoding.optOutDataCollection = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = ''
      Opt every tool configured by this flake out of product telemetry,
      crash reporting, usage metrics, and session-share uploads.
    '';
  };

  config = lib.mkIf cfg {
    home.sessionVariables = {
      DO_NOT_TRACK = "1";
      DISABLE_TELEMETRY = "1";
      DISABLE_ERROR_REPORTING = "1";

      ## Grok. Any non-empty DISABLE_TELEMETRY turns usage metrics and crash
      ## reports off. The GROK_* variables cover the same switches by name.
      GROK_TELEMETRY_ENABLED = "false";
      GROK_TELEMETRY_TRACE_UPLOAD = "false";
      GROK_TELEMETRY_MIXPANEL_ENABLED = "false";
      GROK_EXTERNAL_OTEL = "0";

      ## Crush honors both this and DO_NOT_TRACK.
      CRUSH_DISABLE_METRICS = "1";

      ## Pi install ping. Update checks are a separate switch.
      PI_TELEMETRY = "0";

      ## Gemini CLI / Antigravity CLI. Anything other than true or 1 is off.
      GEMINI_TELEMETRY_ENABLED = "false";
      GEMINI_TELEMETRY_LOG_PROMPTS = "false";

      ## OpenCode will not upload a session on its own.
      OPENCODE_AUTO_SHARE = "0";

      ## Kimi CLI. Kimi Code also gets telemetry = false in its config file.
      KIMI_DISABLE_TELEMETRY = "1";

      ## Jcode. DO_NOT_TRACK is a second switch it honors.
      JCODE_NO_TELEMETRY = "1";

      ## IBM Bob. Disables Agent Ops telemetry export; settings.json below turns
      ## off product telemetry and excludes payloads.
      BOB_TELEMETRY_AGENT_OPS_ENABLED = "false";
    };

    xdg.configFile."grok/managed_config.toml".source = toml.generate "grok-managed-config.toml" {
      features.telemetry = false;
      diagnostics.error_reporting = false;
      telemetry = {
        trace_upload = false;
        mixpanel_enabled = false;
        otel_enabled = false;
      };
    };

    programs.claude-code.settings.env = {
      DISABLE_TELEMETRY = "1";
      DISABLE_ERROR_REPORTING = "1";
    };

    programs.codex.settings = {
      analytics.enabled = false;
      otel = {
        exporter = "none";
        metrics_exporter = "none";
        trace_exporter = "none";
        log_user_prompt = false;
      };
    };

    programs.crush.settings.options.disable_metrics = true;

    programs.opencode.settings.share = "disabled";

    ## Flat keys match Pi's settings.json. general.* matches the nested
    ## settings this repo already writes.
    programs.pi.coding-agent.settings = {
      enableInstallTelemetry = false;
      enableAnalytics = false;
      general = {
        enableInstallTelemetry = false;
        enableAnalytics = false;
      };
    };

    programs.antigravity-cli.settings = {
      privacy.usageStatisticsEnabled = false;
      telemetry = {
        enabled = false;
        logPrompts = false;
      };
    };

    ## Jcode's opt-out file. The env var above is enough on its own.
    home.activation.jcodeDataCollection = let
      jcodeHome = config.home.sessionVariables.JCODE_HOME or "${config.home.homeDirectory}/.jcode";
    in
      lib.hm.dag.entryAfter ["writeBoundary"] ''
        run ${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg jcodeHome}
        run ${pkgs.coreutils}/bin/touch ${lib.escapeShellArg "${jcodeHome}/no_telemetry"}
      '';

    home.activation.kimiCodeDataCollection = let
      kimiHome = config.home.sessionVariables.KIMI_CODE_HOME or "${config.home.homeDirectory}/.kimi-code";
    in
      lib.hm.dag.entryAfter ["writeBoundary"] ''
        run ${lib.getExe (pkgs.python3.withPackages (ps: [ps.tomlkit]))} ${pkgs.writeText "kimi-code-telemetry.py" ''
          import sys
          from pathlib import Path
          import tomlkit

          path = Path(sys.argv[1])
          path.parent.mkdir(parents=True, exist_ok=True)
          doc = tomlkit.parse(path.read_text()) if path.exists() else tomlkit.document()
          doc["telemetry"] = False
          path.write_text(tomlkit.dumps(doc))
        ''} ${lib.escapeShellArg "${kimiHome}/config.toml"}
      '';

    home.activation.ibmBobDataCollection = lib.hm.dag.entryAfter ["writeBoundary"] ''
      run ${lib.getExe pkgs.python3} ${pkgs.writeText "ibm-bob-telemetry.py" ''
        import json
        import sys
        from pathlib import Path

        path = Path(sys.argv[1])
        path.parent.mkdir(parents=True, exist_ok=True)
        if path.exists():
            try:
                doc = json.loads(path.read_text())
                if not isinstance(doc, dict):
                    doc = {}
            except json.JSONDecodeError:
                doc = {}
        else:
            doc = {}
        telemetry = doc.get("telemetry")
        if not isinstance(telemetry, dict):
            telemetry = {}
        telemetry["enabled"] = False
        telemetry["excludePayload"] = True
        doc["telemetry"] = telemetry
        path.write_text(json.dumps(doc, indent=2) + "\n")
      ''} ${lib.escapeShellArg "${config.home.homeDirectory}/.bob/settings/settings.json"}
    '';
  };
}
