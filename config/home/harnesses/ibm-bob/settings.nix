{
  config,
  lib,
  pkgs,
  ...
}: let
  editor = config.home.sessionVariables.EDITOR or "";
  desired = {
    bobShell =
      {
        ## Package updates come from Nix, not Bob's self-updater.
        autoUpdate = false;
        vimMode = true;
      }
      // lib.optionalAttrs (editor != "") {preferredEditor = editor;};
  };
  mergeScript = pkgs.writeText "ibm-bob-settings.py" ''
    import json
    import sys
    from pathlib import Path

    path = Path(sys.argv[1])
    patch = json.loads(sys.argv[2])

    def deep_merge(base, overrides):
        for key, value in overrides.items():
            if isinstance(value, dict) and isinstance(base.get(key), dict):
                deep_merge(base[key], value)
            else:
                base[key] = value
        return base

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

    deep_merge(doc, patch)
    path.write_text(json.dumps(doc, indent=2) + "\n")
  '';
in {
  ## Bob writes runtime state (licenseConsent, bobShell.lastRunVersion, /settings)
  ## into ~/.bob/settings/settings.json, so merge managed defaults in place instead
  ## of linking a read-only Nix store file.
  home.activation.ibmBobSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run ${lib.getExe pkgs.python3} ${mergeScript} \
      ${lib.escapeShellArg "${config.home.homeDirectory}/.bob/settings/settings.json"} \
      ${lib.escapeShellArg (builtins.toJSON desired)}
  '';
}
