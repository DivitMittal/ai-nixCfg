{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  nodejs_24,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "ibm-bob";
  version = "2.1.0";

  # @ibm/bob ships as a self-contained npm bundle (no runtime dependencies)
  # requiring Node.js >= 22.15.0.
  src = fetchurl {
    url = "https://registry.npmjs.org/@ibm/bob/-/bob-${finalAttrs.version}.tgz";
    hash = "sha512-cVVYYIs2od5bETiXZJt9T0rru2eVXUS/8Jjv4Z+LlvHYq4o39hDrBuYAc+eZz+fMssdjXL4gqTdQk9nNq8Ie/A==";
  };

  nativeBuildInputs = [makeWrapper];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/ibm-bob" "$out/bin"
    cp -r package.json dist "$out/lib/ibm-bob/"
    makeWrapper ${lib.getExe nodejs_24} "$out/bin/bob" \
      --add-flags "$out/lib/ibm-bob/dist/bob.js"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    HOME="$TMPDIR" "$out/bin/bob" --version | grep -F "${finalAttrs.version}"
    runHook postInstallCheck
  '';

  meta = {
    description = "IBM Bob Shell — AI coding assistant CLI";
    homepage = "https://bob.ibm.com/";
    license = lib.licenses.unfree;
    maintainers = with lib.maintainers; [DivitMittal];
    platforms = lib.platforms.unix;
    mainProgram = "bob";
  };
})
