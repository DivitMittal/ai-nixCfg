{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  nodejs_22,
}:
buildNpmPackage rec {
  pname = "instagram-cli";
  version = "2.2.0";

  src = fetchFromGitHub {
    owner = "supreme-gg-gg";
    repo = "instagram-cli";
    rev = "ts-v${version}";
    hash = "sha256-1k2HxqnwaBdIjDC4vfK9Nb4FsvLYL/Ii+BdHDwatvWc=";
  };

  nodejs = nodejs_22;
  npmDepsHash = "sha256-uLoLQysBIxIFeUbxahDk6ZI1qNiJ0JGlG/nqjge77r0=";

  meta = {
    description = "Instagram terminal client with non-interactive JSON commands for agents";
    homepage = "https://github.com/supreme-gg-gg/instagram-cli";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [DivitMittal];
    platforms = lib.platforms.unix;
    mainProgram = "instagram-cli";
  };
}
