{
  lib,
  stdenvNoCC,
  makeWrapper,
  uv,
  writeText,
  sources,
}: let
  source = sources.gflow-cli;
  version = lib.removePrefix "v" source.version;
  # cryptography >= 47 stopped publishing x86_64-darwin wheels (pyjwt[crypto]
  # accepts >= 3.4.0); without this cap uv falls back to a Rust source build.
  constraintsFile = writeText "gflow-constraints.txt" "cryptography<47\n";
  constraintsFlag =
    if stdenvNoCC.hostPlatform.system == "x86_64-darwin"
    then "--constraints ${constraintsFile}"
    else "";
in
  stdenvNoCC.mkDerivation {
    pname = "gflow-cli";
    inherit version;

    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;

    nativeBuildInputs = [makeWrapper];

    # Run from PyPI via uv (upstream's supported install path) so uv resolves
    # the Playwright >=1.66,<1.67 driver gflow is tested against rather than
    # the older Playwright in nixpkgs. Pin Python 3.13 (upstream tests 3.11-3.13;
    # uv otherwise picks 3.14). The `chain` (av + pillow) and `tts` (edge-tts)
    # extras enable `video assemble`/`captions`/`chain` and `voice tts` out of
    # the box. Bump with `pkgs-update`, not `gflow update`.
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/bin"
      for name in gflow gflow-cli flow; do
        makeWrapper ${lib.getExe uv} "$out/bin/$name" \
          --add-flags "tool run --python 3.13 ${constraintsFlag} --from gflow-cli[chain,tts]==${version} gflow" \
          --set-default GFLOW_CLI_UPDATE_CHECK 0 \
          --set-default GFLOW_CLI_TELEMETRY off \
          --set-default DO_NOT_TRACK 1
      done
      runHook postInstall
    '';

    passthru = {
      inherit version;
    };

    meta = {
      description = "Google Flow MCP server and CLI: Veo 3.1 and Omni video, Nano Banana images";
      homepage = "https://github.com/ffroliva/gflow-cli";
      license = lib.licenses.mit;
      maintainers = with lib.maintainers; [DivitMittal];
      platforms = lib.platforms.unix;
      mainProgram = "gflow";
    };
  }
