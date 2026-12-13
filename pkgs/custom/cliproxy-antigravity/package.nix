## CLIProxyAPI plugin that serves models through Google's official
## Antigravity CLI, by running `agy -p` per request or a resident `agy acp`.
## It is a CGO shared library, so only a CLIProxyAPI build with plugin support
## can load it; the CLIProxyAPIPlus `no-plugin` archives packaged here
## (cliproxyapi-plus) cannot.
{
  lib,
  stdenvNoCC,
  unzip,
  sources,
}: let
  inherit (stdenvNoCC.hostPlatform) system;
  source = sources.${"cliproxy-antigravity-${system}"} or null;
  ext = stdenvNoCC.hostPlatform.extensions.sharedLibrary;
in
  lib.throwIfNot (source != null) "cliproxy-antigravity: unsupported system ${system}"
  stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "cliproxy-antigravity";
    inherit (source) version src;

    nativeBuildInputs = [unzip];
    sourceRoot = ".";
    dontConfigure = true;
    dontBuild = true;
    dontFixup = true;

    ## CLIProxyAPI scans <plugins dir>/<goos>/<goarch>/ and the plugins dir
    ## itself for <id>.so (or .dylib); the plugin id must stay
    ## `cliproxy-antigravity`. The `.so` -> `.dylib` naming follows upstream.
    passthru.pluginFile = "cliproxy-antigravity${ext}";

    installPhase = ''
      runHook preInstall
      install -Dm755 cliproxy-antigravity${ext} \
        $out/lib/cliproxyapi/plugins/cliproxy-antigravity${ext}
      runHook postInstall
    '';

    meta = {
      description = "CLIProxyAPI plugin that serves models through Google's official Antigravity CLI (agy)";
      homepage = "https://github.com/adeebahmad01/cliproxy-antigravity";
      changelog = "https://github.com/adeebahmad01/cliproxy-antigravity/blob/v${finalAttrs.version}/CHANGELOG.md";
      license = lib.licenses.mit;
      maintainers = with lib.maintainers; [DivitMittal];
      platforms = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  })
