{
  lib,
  stdenvNoCC,
  fetchurl,
  versionCheckHook,
}: let
  inherit (stdenvNoCC.hostPlatform) system;
  targets = {
    x86_64-darwin = {
      triple = "x86_64-apple-darwin";
      sha256 = "96b59360da1c675ca72edf08ee72abe730c82f6ec64591904fa238cf9df72b73";
    };
    aarch64-darwin = {
      triple = "aarch64-apple-darwin";
      sha256 = "97594479191b50e0b47b6b3db6f7e7ac3ad812b982a79a82a8c7596b166309c0";
    };
    x86_64-linux = {
      triple = "x86_64-unknown-linux-musl";
      sha256 = "0fee052e761f3c36ac83c39f2003ab3b5c58d36059f1ab3c4457051f6b1700ff";
    };
    aarch64-linux = {
      triple = "aarch64-unknown-linux-musl";
      sha256 = "fa489ca807cd731157b66f736d5107e56544f3c01167689bb48163e3dfe82c8b";
    };
  };
  target = targets.${system};
in
  stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "zeroclaw-bin";
    version = "0.9.1";
    src = fetchurl {
      url = "https://github.com/zeroclaw-labs/zeroclaw/releases/download/v${finalAttrs.version}/zeroclaw-${target.triple}.tar.gz";
      inherit (target) sha256;
    };
    sourceRoot = ".";
    dontStrip = true;
    installPhase = ''
      runHook preInstall
      install -Dm755 zeroclaw "$out/bin/zeroclaw"
      runHook postInstall
    '';
    nativeInstallCheckInputs = [versionCheckHook];
    doInstallCheck = true;
    meta = {
      description = "ZeroClaw personal agent runtime";
      homepage = "https://github.com/zeroclaw-labs/zeroclaw";
      mainProgram = "zeroclaw";
      platforms = builtins.attrNames targets;
      license = [lib.licenses.mit lib.licenses.asl20];
    };
  })
