{
  lib,
  stdenvNoCC,
  sources,
}: let
  # nvfetcher tracks one prebuilt bundle per platform; run `pkgs-update` to bump.
  source = sources.${"terminal-browser-${stdenvNoCC.hostPlatform.system}"} or null;
in
  lib.throwIfNot (source != null) "terminal-browser: unsupported system ${stdenvNoCC.hostPlatform.system}"
  stdenvNoCC.mkDerivation (_finalAttrs: {
    pname = "terminal-browser";
    version = lib.removePrefix "v" source.version;
    inherit (source) src;

    sourceRoot = "terminal-browser";
    dontConfigure = true;
    dontBuild = true;
    # Keep the signed Electron app bundle intact.
    dontFixup = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/libexec $out/bin
      cp -R . $out/libexec/terminal-browser
      # The launcher resolves its root through symlinks.
      ln -s $out/libexec/terminal-browser/bin/terminal-browser $out/bin/terminal-browser
      runHook postInstall
    '';

    meta = with lib; {
      description = "A real browser that runs inside your terminal";
      homepage = "https://github.com/zenbu-labs/terminal-browser";
      license = licenses.mit;
      maintainers = with maintainers; [DivitMittal];
      platforms = ["x86_64-darwin" "aarch64-darwin"];
      mainProgram = "terminal-browser";
      sourceProvenance = [sourceTypes.binaryNativeCode];
    };
  })
