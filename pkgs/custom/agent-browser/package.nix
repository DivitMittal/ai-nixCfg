{
  lib,
  stdenvNoCC,
  sources,
}: let
  # Prebuilt native release binary, one nvfetcher entry per platform.
  # The npm package only wraps this binary through a postinstall step that
  # `bunx` never runs, which made the bunx wrapper hang.
  source = sources.${"agent-browser-${stdenvNoCC.hostPlatform.system}"} or null;
in
  lib.throwIfNot (source != null) "agent-browser: unsupported system ${stdenvNoCC.hostPlatform.system}"
  stdenvNoCC.mkDerivation (_finalAttrs: {
    pname = "agent-browser";
    version = lib.removePrefix "v" source.version;
    inherit (source) src;

    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;

    installPhase = ''
      runHook preInstall
      install -Dm555 $src $out/bin/agent-browser
      runHook postInstall
    '';

    meta = with lib; {
      description = "Headless browser automation CLI for AI agents";
      homepage = "https://github.com/vercel-labs/agent-browser";
      license = licenses.asl20;
      maintainers = with maintainers; [DivitMittal];
      platforms = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];
      mainProgram = "agent-browser";
      sourceProvenance = [sourceTypes.binaryNativeCode];
    };
  })
