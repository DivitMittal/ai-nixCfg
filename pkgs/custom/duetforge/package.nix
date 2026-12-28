{
  lib,
  rustPlatform,
  sources,
}: let
  source = sources.duetforge;
in
  rustPlatform.buildRustPackage {
    pname = "duetforge";
    version = "0.1.0-unstable-${source.date}";
    inherit (source) src;

    cargoLock = source.cargoLock."Cargo.lock";

    # 1. Upstream's client.rs computes euid() via /proc/<pid> with unwrap_or(0).
    #    macOS has no /proc, so euid() always returned 0 and rejected every
    #    non-root DUETFORGE_HOME directory at runtime and in unit tests.
    # 2. On macOS, browser_detect.rs only probes ~/Applications and /Applications,
    #    missing Nix-profile/Home Manager browsers on PATH and in Nix app dirs.
    postPatch = ''
      substituteInPlace crates/duetforge-cli/src/client.rs \
        --replace-fail \
          'fn euid() -> u32 {
          use std::os::unix::fs::MetadataExt;
          let pid = std::process::id();
          std::fs::metadata(format!("/proc/{pid}"))
              .map(|m| m.uid())
              .unwrap_or(0)
      }' \
          'fn euid() -> u32 {
          extern "C" {
              fn geteuid() -> u32;
          }
          unsafe { geteuid() }
      }'

      substituteInPlace crates/duetforge-cli/src/browser_detect.rs \
        --replace-fail \
          '    #[cfg(target_os = "macos")]
          let (dirs, files): (Vec<PathBuf>, &[&str]) = (
              env::var_os("HOME")
                  .map(|h| PathBuf::from(h).join("Applications"))
                  .into_iter()
                  .chain([PathBuf::from("/Applications")])
                  .collect(),
              match name {
                  "chrome" => &["Google Chrome.app/Contents/MacOS/Google Chrome"],
                  "chromium" => &["Chromium.app/Contents/MacOS/Chromium"],
                  _ => &["Opera.app/Contents/MacOS/Opera"],
              },
          );' \
          '    #[cfg(target_os = "macos")]
          let (dirs, files): (Vec<PathBuf>, &[&str]) = (
              env::var_os("HOME")
                  .into_iter()
                  .flat_map(|h| {
                      let apps = PathBuf::from(h).join("Applications");
                      [apps.join("Home Manager Apps"), apps]
                  })
                  .chain([
                      PathBuf::from("/Applications/Nix Apps"),
                      PathBuf::from("/Applications"),
                  ])
                  .chain(env::split_paths(&env::var_os("PATH").unwrap_or_default()))
                  .collect(),
              match name {
                  "chrome" => &[
                      "Google Chrome.app/Contents/MacOS/Google Chrome",
                      "google-chrome",
                      "google-chrome-stable",
                  ],
                  "chromium" => &[
                      "Chromium.app/Contents/MacOS/Chromium",
                      "chromium",
                      "chromium-browser",
                  ],
                  _ => &["Opera.app/Contents/MacOS/Opera", "opera", "opera-stable"],
              },
          );'
    '';

    meta = {
      description = "Rust engine for Claude Duet with local HTTP/SSE/Responses API, idempotent SQLite ledger, CDP browser bridge, and MCP stdio server";
      homepage = "https://github.com/flaviomartil/duetforge";
      license = lib.licenses.mit;
      maintainers = with lib.maintainers; [DivitMittal];
      platforms = lib.platforms.unix;
      mainProgram = "duetforge";
    };
  }
