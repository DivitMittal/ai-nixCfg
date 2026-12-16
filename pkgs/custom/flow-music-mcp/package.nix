{
  lib,
  stdenvNoCC,
  autoPatchelfHook,
  makeWrapper,
  glibc,
  gcc-unwrapped,
  google-chrome,
  chromium,
  sources,
}: let
  # nvfetcher tracks one entry per platform release binary; select by current system.
  source = sources.${"flow-music-mcp-${stdenvNoCC.hostPlatform.system}"} or null;

  # Upstream only probes hardcoded /Applications and /usr/bin paths, missing
  # Nix-profile browsers. Default to the same browser infra-nixCfg installs.
  chrome =
    if lib.meta.availableOn stdenvNoCC.hostPlatform google-chrome
    then google-chrome
    else chromium;
in
  lib.throwIfNot (source != null) "flow-music-mcp: unsupported system ${stdenvNoCC.hostPlatform.system}"
  stdenvNoCC.mkDerivation (_finalAttrs: {
    pname = "flow-music-mcp";
    inherit (source) version src;

    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;

    nativeBuildInputs =
      [makeWrapper]
      ++ lib.optional stdenvNoCC.hostPlatform.isLinux autoPatchelfHook;
    buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [
      glibc
      gcc-unwrapped.lib
    ];

    installPhase = ''
      runHook preInstall
      install -Dm755 "$src" "$out/libexec/flow-music-mcp/flow-music-mcp"
      makeWrapper "$out/libexec/flow-music-mcp/flow-music-mcp" "$out/bin/flow-music-mcp" \
        --set-default FLOW_MUSIC_MCP_CHROME ${lib.getExe chrome}
      runHook postInstall
    '';

    meta = {
      description = "Google Flow Music MCP server for Lyria song generation, editing, stems, and playlists";
      homepage = "https://github.com/ByteLandTechnology/flow-music-mcp";
      license = lib.licenses.mit;
      maintainers = with lib.maintainers; [DivitMittal];
      platforms = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];
      mainProgram = "flow-music-mcp";
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  })
