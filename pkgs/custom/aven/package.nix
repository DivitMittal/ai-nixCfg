{
  lib,
  stdenvNoCC,
  sources,
}: let
  system = stdenvNoCC.hostPlatform.system;
  source = sources.${"aven-${system}"} or null;
in
  lib.throwIfNot (source != null) "aven: unsupported system ${system}"
  stdenvNoCC.mkDerivation (_finalAttrs: {
    pname = "aven";
    version = lib.removePrefix "v" source.version;
    inherit (source) src;

    sourceRoot = ".";
    dontConfigure = true;
    dontBuild = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 aven $out/bin/aven
      runHook postInstall
    '';

    meta = {
      description = "Local-first task manager with a TUI for people and a CLI, skill and MCP server for coding agents";
      homepage = "https://aventasks.dev";
      changelog = "https://github.com/raine/aven/blob/${source.version}/CHANGELOG.md";
      license = lib.licenses.mit;
      maintainers = with lib.maintainers; [DivitMittal];
      platforms = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];
      mainProgram = "aven";
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  })
