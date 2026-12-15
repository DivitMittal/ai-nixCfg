{
  lib,
  fetchFromGitHub,
  aws-lc,
  openssl,
  pkg-config,
  perl,
  rustPlatform,
}:
rustPlatform.buildRustPackage rec {
  pname = "x-cli";
  version = "6.0.0-unstable-2026-12-13";

  src = fetchFromGitHub {
    owner = "sferik";
    repo = "x-cli";
    rev = "84197991430ed01164f80b77b4289e2593b39415";
    hash = "sha256-2vTGAFCCNjkC9ThQLQR/IXgGr427v4ukSlExkTbumyY=";
  };

  cargoHash = "sha256-wPlFH21jj3pGAJAhj47mK5UO1qAR28LcPwBSGBZMo54=";

  __structuredAttrs = true;

  nativeBuildInputs = [
    pkg-config
    perl
  ];

  buildInputs = [
    aws-lc
    openssl
  ];

  meta = {
    description = "Command-line interface for the X API, including profile editing";
    homepage = "https://github.com/sferik/x-cli";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [DivitMittal];
    platforms = lib.platforms.unix;
    mainProgram = "x";
  };
}
