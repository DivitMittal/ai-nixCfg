{
  lib,
  stdenvNoCC,
  makeWrapper,
  sources,
}: let
  # nvfetcher tracks one entry per platform release archive; select by current system.
  source = sources.${"treg-${stdenvNoCC.hostPlatform.system}"} or null;
in
  lib.throwIfNot (source != null) "treg: unsupported system ${stdenvNoCC.hostPlatform.system}"
  stdenvNoCC.mkDerivation (_finalAttrs: {
    pname = "treg";
    inherit (source) version src;

    sourceRoot = ".";

    dontConfigure = true;
    dontBuild = true;

    nativeBuildInputs = [makeWrapper];

    # The store binary cannot self-update (upstream's Method check only detects
    # Homebrew and npm, not /nix/store), and telemetry defaults off.
    installPhase = ''
      runHook preInstall
      install -Dm755 treg "$out/libexec/treg/treg"
      makeWrapper "$out/libexec/treg/treg" "$out/bin/treg" \
        --set-default TREG_NO_AUTO_UPDATE 1 \
        --set-default TREG_TELEMETRY 0
      runHook postInstall
    '';

    meta = {
      description = "Tool catalog and credential proxy CLI for coding agents";
      homepage = "https://treg.to";
      changelog = "https://github.com/superdesigndev/treg/blob/v${source.version}/CHANGELOG.md";
      # Apache-2.0 with hosted-service restriction (Additional Terms).
      license = lib.licenses.unfreeRedistributable;
      maintainers = with lib.maintainers; [DivitMittal];
      platforms = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];
      mainProgram = "treg";
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  })
