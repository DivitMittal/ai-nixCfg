{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:
buildGoModule rec {
  pname = "mattn-bsky";
  version = "0.0.82";

  src = fetchFromGitHub {
    owner = "mattn";
    repo = "bsky";
    rev = "v${version}";
    hash = "sha256-2Qtr9Q01ZbjfrZFw8315hDGiX2CmyQ0ru1MhqTvdjVw=";
  };

  vendorHash = "sha256-pICYDE5rpGdyII53Ucxx2u51MG604/yjz9W9xsO3ZLs=";

  meta = {
    description = "Scriptable Bluesky CLI with timelines, posting, messaging and profile editing";
    homepage = "https://github.com/mattn/bsky";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [DivitMittal];
    platforms = lib.platforms.unix;
    mainProgram = "bsky";
  };
}
