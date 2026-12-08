{
  lib,
  stdenvNoCC,
  autoPatchelfHook,
  glibc,
  gcc-unwrapped,
  openssl,
  sources,
}: let
  # Release binary, published for x86_64-linux only.
  source = sources.${"leetui-${stdenvNoCC.hostPlatform.system}"} or null;
in
  lib.throwIfNot (source != null) "leetui: unsupported system ${stdenvNoCC.hostPlatform.system}"
  stdenvNoCC.mkDerivation (_finalAttrs: {
    pname = "leetui";
    version = lib.removePrefix "v" source.version;
    inherit (source) src;

    sourceRoot = ".";
    dontConfigure = true;
    dontBuild = true;

    nativeBuildInputs = [autoPatchelfHook];
    buildInputs = [
      glibc
      gcc-unwrapped.lib
      openssl
    ];

    installPhase = ''
      runHook preInstall
      install -Dm755 leetui $out/bin/leetui
      runHook postInstall
    '';

    meta = {
      description = "LeetCode in the terminal";
      homepage = "https://github.com/akarsh1995/leetcode-tui";
      license = lib.licenses.mit;
      maintainers = with lib.maintainers; [DivitMittal];
      platforms = ["x86_64-linux"];
      mainProgram = "leetui";
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  })
