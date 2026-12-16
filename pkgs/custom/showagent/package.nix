{
  lib,
  stdenvNoCC,
  sources,
}: let
  source = sources.${"showagent-${stdenvNoCC.hostPlatform.system}"};
in
  stdenvNoCC.mkDerivation {
    pname = "showagent";
    version = lib.removePrefix "v" source.version;
    inherit (source) src;
    dontUnpack = true;
    dontStrip = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 "$src" "$out/bin/showagent"
      runHook postInstall
    '';

    meta = {
      description = "Browse, resume and transfer sessions between coding agents";
      homepage = "https://github.com/aytzey/showagent";
      mainProgram = "showagent";
      platforms = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];
    };
  }
