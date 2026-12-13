{
  lib,
  stdenvNoCC,
  sources,
}: let
  system = stdenvNoCC.hostPlatform.system;
  source = sources.${"gc-runtime-rex-${system}"} or null;
in
  lib.throwIfNot (source != null) "gc-runtime-rex: unsupported system ${system}"
  stdenvNoCC.mkDerivation (_finalAttrs: {
    pname = "gc-runtime-rex";
    version = lib.removePrefix "v" source.version;
    inherit (source) src;

    # The release asset is the bare executable, not an archive.
    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 $src $out/bin/gc-runtime-rex
      runHook postInstall
    '';

    meta = {
      description = "Gas City runtime provider that runs agent sessions as native Rex terminal panes";
      homepage = "https://github.com/docbobo/rex-gascity";
      changelog = "https://github.com/docbobo/rex-gascity/releases/tag/${source.version}";
      license = lib.licenses.mit;
      maintainers = with lib.maintainers; [DivitMittal];
      platforms = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];
      mainProgram = "gc-runtime-rex";
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  })
