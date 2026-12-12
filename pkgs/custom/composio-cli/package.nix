{
  lib,
  stdenvNoCC,
  makeWrapper,
  sources,
}: let
  # nvfetcher tracks one entry per platform release archive; select by current system.
  source = sources.${"composio-cli-${stdenvNoCC.hostPlatform.system}"} or null;
in
  lib.throwIfNot (source != null) "composio-cli: unsupported system ${stdenvNoCC.hostPlatform.system}"
  stdenvNoCC.mkDerivation (_finalAttrs: {
    pname = "composio-cli";
    inherit (source) version src;

    dontConfigure = true;
    dontBuild = true;
    # Bun-compiled executable: stripping/patching corrupts the embedded payload.
    dontStrip = true;
    dontPatchELF = true;

    nativeBuildInputs = [makeWrapper];

    # The CLI loads support files (helpers, ACP adapters, services) beside the
    # executable, so the whole bundle is kept together under libexec.
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/libexec/composio"
      cp -R . "$out/libexec/composio/"
      makeWrapper "$out/libexec/composio/composio" "$out/bin/composio" \
        --set-default COMPOSIO_DISABLE_TELEMETRY 1 \
        --set-default COMPOSIO_CLI_TELEMETRY_DISABLED 1
      runHook postInstall
    '';

    meta = {
      description = "Composio universal CLI: run 1000+ SaaS toolkits from the terminal";
      homepage = "https://github.com/ComposioHQ/composio";
      license = lib.licenses.mit;
      maintainers = with lib.maintainers; [DivitMittal];
      platforms = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];
      mainProgram = "composio";
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  })
