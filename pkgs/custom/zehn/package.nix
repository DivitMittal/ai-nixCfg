{
  lib,
  stdenvNoCC,
  sources,
}: let
  # Prebuilt binaries from the rolling `nightly` release tag, pinned by commit
  # in nvfetcher. The version-tagged source no longer builds on zig 0.15 or 0.17.
  source = sources.${"zehn-${stdenvNoCC.hostPlatform.system}"} or null;
in
  lib.throwIfNot (source != null) "zehn: unsupported system ${stdenvNoCC.hostPlatform.system}"
  stdenvNoCC.mkDerivation (_finalAttrs: {
    pname = "zehn";
    version = source.version;
    inherit (source) src;

    sourceRoot = ".";
    dontConfigure = true;
    dontBuild = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 */zehn $out/bin/zehn
      runHook postInstall
    '';

    meta = {
      description = "Fuzzy-find any prompt across claude, codex, pi and opencode histories, then resume that session";
      homepage = "https://github.com/al3rez/zehn";
      license = {
        fullName = "PolyForm Noncommercial 1.0.0";
        url = "https://polyformproject.org/licenses/noncommercial/1.0.0/";
        free = false;
      };
      maintainers = with lib.maintainers; [DivitMittal];
      platforms = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];
      mainProgram = "zehn";
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  })
