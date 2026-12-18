{
  lib,
  stdenvNoCC,
  sources,
}: let
  source = sources.${"dagu-${stdenvNoCC.hostPlatform.system}"} or null;
in
  lib.throwIfNot (source != null) "dagu: unsupported system ${stdenvNoCC.hostPlatform.system}"
  stdenvNoCC.mkDerivation {
    pname = "dagu";
    inherit (source) version src;

    sourceRoot = ".";
    dontConfigure = true;
    dontBuild = true;

    # Upstream release binaries are static Go builds with the web UI embedded.
    installPhase = ''
      runHook preInstall
      install -Dm755 dagu $out/bin/dagu
      runHook postInstall
    '';

    meta = with lib; {
      description = "Declarative YAML workflow engine with a built-in scheduler, web UI and MCP server";
      homepage = "https://github.com/dagucloud/dagu";
      license = licenses.gpl3Plus;
      maintainers = with maintainers; [DivitMittal];
      platforms = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];
      mainProgram = "dagu";
      sourceProvenance = [sourceTypes.binaryNativeCode];
    };
  }
