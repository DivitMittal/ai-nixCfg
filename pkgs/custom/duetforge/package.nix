{
  lib,
  rustPlatform,
  sqlite,
  sources,
}: let
  source = sources.duetforge;
in
  rustPlatform.buildRustPackage {
    pname = "duetforge";
    version = "0.1.0-unstable-${source.date}";
    inherit (source) src;

    cargoLock = source.cargoLock."Cargo.lock";

    # duetforge-cli links against system libsqlite3.
    buildInputs = [sqlite];

    # Needs a real Chromium executable, which the build sandbox lacks.
    checkFlags = ["--skip=virtual_display_validates_bounds_and_replaces_cdp_settings"];

    # 1. Upstream's client.rs computes euid() via /proc/<pid> with unwrap_or(0).
    #    macOS has no /proc, so euid() always returned 0 and rejected every
    #    non-root DUETFORGE_HOME directory at runtime and in unit tests.
    # 2. On macOS, browser_detect.rs only probes ~/Applications and /Applications,
    #    missing Nix-profile/Home Manager browsers on PATH and in Nix app dirs.
    # 3. Chromium CDP Network.setCookies rejects __Host-* cookies when `domain`
    #    is set (-32602 Invalid cookie fields); pass `url` instead of `domain`.
    # 4. duetforge-api writes camelCase `httpOnly`/`sameSite` into session.json
    #    (Playwright storageState format), while duetforge-browser's Cookie
    #    struct only accepted snake_case `http_only`/`same_site`. Silently
    #    dropping `httpOnly` caused Chrome CDP to reject `__Host-Http-*`
    #    cookies with -32602 Invalid cookie fields. Accept both via serde alias.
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

      substituteInPlace crates/duetforge-browser/src/cdp_driver.rs \
        --replace-fail \
          'fn cookie_to_param(c: &Cookie) -> CookieParam {
          let mut p = CookieParam::new(c.name.clone(), c.value.clone());
          p.domain = c.domain.clone();' \
          'fn cookie_to_param(c: &Cookie) -> CookieParam {
          let mut p = CookieParam::new(c.name.clone(), c.value.clone());
          if c.name.starts_with("__Host-") {
              if let Some(d) = c.domain.as_deref() {
                  p.url = Some(format!("https://{}/", d.trim_start_matches(".")));
              }
          } else {
              p.domain = c.domain.clone();
          }'

      substituteInPlace crates/duetforge-browser/src/session.rs \
        --replace-fail \
          '    #[serde(default, skip_serializing_if = "Option::is_none")]
          pub http_only: Option<bool>,
          #[serde(default, skip_serializing_if = "Option::is_none")]
          pub secure: Option<bool>,
          /// "Strict" | "Lax" | "None" (Playwright storage-state spelling).
          #[serde(default, skip_serializing_if = "Option::is_none")]
          pub same_site: Option<String>,' \
          '    #[serde(default, alias = "httpOnly", skip_serializing_if = "Option::is_none")]
          pub http_only: Option<bool>,
          #[serde(default, skip_serializing_if = "Option::is_none")]
          pub secure: Option<bool>,
          /// "Strict" | "Lax" | "None" (Playwright storage-state spelling).
          #[serde(default, alias = "sameSite", skip_serializing_if = "Option::is_none")]
          pub same_site: Option<String>,'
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
