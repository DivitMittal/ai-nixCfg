<div align="center">
  <h1>ai-nixCfg</h1>
  <strong>Declarative Nix flake for AI coding harnesses, reusable Home Manager modules, custom agent tooling, and ephemeral AI shells.</strong>
</div>

<div align="center">
  <a href="https://github.com/DivitMittal/ai-nixCfg/actions/workflows/flake-check.yml">
    <img src="https://github.com/DivitMittal/ai-nixCfg/actions/workflows/flake-check.yml/badge.svg" alt="flake-check" />
  </a>
  <a href="https://github.com/DivitMittal/ai-nixCfg/actions/workflows/flake-lock-update.yml">
    <img src="https://github.com/DivitMittal/ai-nixCfg/actions/workflows/flake-lock-update.yml/badge.svg" alt="flake-lock-update" />
  </a>
  <a href="https://github.com/DivitMittal/ai-nixCfg/actions/workflows/pkgs-update.yml">
    <img src="https://github.com/DivitMittal/ai-nixCfg/actions/workflows/pkgs-update.yml/badge.svg" alt="pkgs-update" />
  </a>
</div>

______________________________________________________________________

## What Is This?

`ai-nixCfg` is a modular, cross-platform (`x86_64`/`aarch64` Linux and macOS) Nix flake that packages and configures a full AI engineering stack. Rather than duplicating prompts, rules, MCP servers, and privacy settings across every assistant, it separates **reusable Home Manager modules**, **custom packages**, and a **shared pure-data content library** from a composable personal configuration.

```mermaid
graph TD
    F[flake.nix] --> FL[flake/<br/>apps · sandnix · tests · CI]
    F --> MOD[modules/<br/>reusable HM modules]
    F --> PKG[pkgs/<br/>custom + upstream packages]
    F --> CFG[config/<br/>composed HM configuration]

    CFG --> HAR[harnesses/<br/>Claude · Codex · Copilot · OpenCode<br/>Crush · Antigravity · Jcode · Kimi · Pi]
    CFG --> PER[persistent/<br/>Hermes Agent · OpenClaw]
    CFG --> ECO[ecosystem/<br/>MCP · proxies · orchestration · tasks<br/>browser/mobile · voice · media/comms · privacy]
    COM[_common/<br/>commands · skills · agents · rules] -. rendered per tool .-> HAR
```

### Repository Layers

| Layer | Path | What It Provides |
|-------|------|------------------|
| **Modules** | `modules/home/` | Reusable Home Manager modules (`codex`, `crush`, `jcode`, `n8n`, `talon`, `cliproxyapi`, `gnhf`) with typed options and activation-time config merging. |
| **Packages** | `pkgs/` | 30+ custom packages (`nvfetcher`-tracked) for agent CLIs, browsers, MCP servers, media, and comms — re-exported alongside `llm-agents.nix` and `nix-steipete-tools`. |
| **Configuration** | `config/home/` | Composable personal AI environment: coding harnesses backed by a single `_common/` prompt/skill/agent/rule library, persistent agents, shared MCP servers, proxies & token optimizers, orchestration/task tools, browser & mobile automation, voice input, and a unified telemetry opt-out. |
| **Flake & CI** | `flake/` | Ephemeral `#ai` shell, `sandnix`-sandboxed `#claude-sandboxed` app, eval & integration checks (`flake/tests.nix`), devshell, treefmt, and generated GitHub Actions workflows. |

### Capability Highlights

- **Write-once agent context (`config/home/harnesses/_common/`)**: Shared commands, skills, subagents, and rules live as pure data and are rendered into each harness's native format (frontmatter, prompts, skills, or context files).
- **Multi-harness & persistent agents**: Declarative setups for Claude Code, Codex, Copilot CLI, OpenCode, Crush, Antigravity CLI, Jcode, Kimi Code, and Pi (`pi-rust` + optional TypeScript Pi), plus persistent agents (Hermes Agent, OpenClaw).
- **Proxies & token optimization**: Optional local or LAN `cliproxyapi` gateway, `headroom` + `rtk` output compression, and `ponytail`/`caveman` workflow helpers.
- **Automation, orchestration & tasks**: Shared MCP servers (`deepwiki`, `octocode`, `exa`), browser & mobile automation (`lightpanda`, `agent-browser`, `playwright`, `artemis`, `maestro`), multi-agent orchestration (`gascity` + Rex runtime, `openspec`, `n8n`, `gnhf`), and task/review tooling (`aven`, `beads`, `lumen`).
- **Domain CLIs & voice**: LLM/retrieval CLIs (`aichat`, `fabric`, `ck`, `codegraph`), creative/media CLIs (ElevenLabs, Higgsfield, Google Flow), opt-in messaging/social launchers (WhatsApp, Discord, Bluesky, Mastodon, Matrix, Telegram, Spotify), and Talon voice programming.
- **Privacy by default**: `aiCoding.optOutDataCollection` disables product telemetry, crash reporting, and session auto-sharing across every configured tool from a single toggle.

______________________________________________________________________

## Quick Try (No Installation)

Drop into an ephemeral shell with the full CLI toolchain on `PATH` (nothing is written to `$HOME`):

```sh
nix run github:DivitMittal/ai-nixCfg#ai --impure
```

> `--impure` lets the app read `$USER` and `$HOME` to satisfy Home Manager evaluation.

Run Claude Code inside a platform sandbox (`sandbox-exec` on macOS, `landrun` on Linux):

```sh
nix run github:DivitMittal/ai-nixCfg#claude-sandboxed
```

______________________________________________________________________

## Using Downstream

Add `ai-nixCfg` as a flake input:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ai-nixCfg = {
      url = "github:DivitMittal/ai-nixCfg";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
```

### Binary Caches

`flake.nix` declares `extra-substituters` for `cache.numtide.com`, `pi.cachix.org`, and `nix-community.cachix.org`. Pass `--accept-flake-config` or add them to your Nix configuration to avoid building upstream agent packages from source.

### 1. Install Individual Packages

Every custom package in `pkgs/` plus re-exported `llm-agents` and `nix-steipete-tools` derivations are exposed under `packages.<system>`:

```nix
{inputs, pkgs, ...}: {
  home.packages = with inputs.ai-nixCfg.packages.${pkgs.stdenv.hostPlatform.system}; [
    aven
    lightpanda
    wacli
    discrawl
    jcode
  ];
}
```

Inspect the full list for your system with `nix flake show github:DivitMittal/ai-nixCfg`.

### 2. Import Reusable Home Manager Modules

Use individual modules without pulling in the personal configuration:

```nix
{inputs, ...}: {
  imports = [
    inputs.ai-nixCfg.homeManagerModules.codex
    inputs.ai-nixCfg.homeManagerModules.crush
    inputs.ai-nixCfg.homeManagerModules.jcode
    inputs.ai-nixCfg.homeManagerModules.n8n
    inputs.ai-nixCfg.homeManagerModules.talon
    # Or import all modules (also includes cliproxyapi and gnhf):
    # inputs.ai-nixCfg.homeManagerModules.default
  ];

  programs.codex.enable = true;
  programs.crush.enable = true;
}
```

| Export | Configures |
|--------|------------|
| `codex` | Skills, prompts, custom terminal pets, and optional background daemon sync |
| `crush` | Typed MCP servers, LSPs, permissions, and commands (`crush.json`) |
| `jcode` | Declarative provider profiles merged at activation; API keys stay in env files |
| `n8n` | Pinned `n8n` launcher and optional Linux user service |
| `talon` | Talon voice programming setup and `talon-community` store link |
| `default` | All of the above, plus `cliproxyapi` (local/remote LLM proxy) and `gnhf` |

### 3. Import the Full Composed Configuration

The personal configuration is exported as a raw Home Manager module at `homeManagerConfigurations.default` (aliased as `homeManagerConfigurations.Cfg`):

```nix
{inputs, lib, ...}: {
  imports = [inputs.ai-nixCfg.homeManagerConfigurations.default];

  # Required by some bundled configs (e.g. aichat) if your host doesn't set it:
  home.sessionVariables.EDITOR = lib.mkDefault "vim";

  # Recommended overrides for downstream consumers:
  aiNixCfg = {
    guiApps.enable = false;             # Requires a host brew-nix overlay on Darwin
    voice.installDarwinApps = false;    # Same; set voice.enable = false to skip Talon too
  };

  # Personal config points cliproxyapi at a LAN host; disable or switch to local mode:
  programs.cliproxyapi.enable = lib.mkForce false;

  # Telemetry opt-out is enabled by default across all tools:
  # aiCoding.optOutDataCollection = false;
}
```

> **Prerequisites & Notes**
>
> - Enable `nixpkgs.config.allowUnfree = true` in your host/Home Manager `pkgs`.
> - `x86_64-darwin` is supported via a pinned `nixpkgs-26.05-darwin` input; some upstream bundles (such as OpenClaw and Hermes Agent) are `aarch64-darwin` or platform-specific.
> - Optional agenix secret wiring (`config/home/provider-keys.nix`) and Rex terminal hooks (`config/home/rex.nix`) activate automatically only when the corresponding host modules are present; otherwise they are no-ops.

______________________________________________________________________

## Development & Verification

```sh
nix develop                                   # Enter devshell (nixd, alejandra, nvfetcher, apm)
nix fmt                                       # Format Nix files (alejandra + deadnix + statix)
nix -vL flake check --impure --no-build       # Evaluate flake across checks
nix -L flake check --impure                   # Run module tests, config checks, and pre-commit hooks
nix run .#render-workflows                    # Regenerate .github/workflows/*.yml (do not hand-edit)
```

Inside `nix develop`, run `pkgs-update` to refresh `pkgs/_sources/` via `nvfetcher`.

## Related

- [DivitMittal/infra-nixCfg](https://github.com/DivitMittal/infra-nixCfg) — Parent NixOS/Darwin/Home Manager infrastructure repository (supplies shared `customLib` helpers).
