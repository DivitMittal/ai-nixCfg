<div align="center">
    <h1>ai-nixCfg</h1>
    <strong>Nix home-manager modules and personal configurations for AI coding assistants, LLM tools, MCP integrations, voice input, and agent orchestration.</strong>
</div>

______________________________________________________________________

<div align="center">
    <a href="https://github.com/DivitMittal/ai-nixCfg/actions/workflows/flake-check.yml">
        <img src="https://github.com/DivitMittal/ai-nixCfg/actions/workflows/flake-check.yml/badge.svg" alt="nix-flake-check"/>
    </a>
    <a href="https://github.com/DivitMittal/ai-nixCfg/actions/workflows/flake-lock-update.yml">
        <img src="https://github.com/DivitMittal/ai-nixCfg/actions/workflows/flake-lock-update.yml/badge.svg" alt="flake-lock-update"/>
    </a>
</div>

______________________________________________________________________

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Quick Start](#quick-start)
- [As a Flake Input](#as-a-flake-input)
- [Using Reusable Modules](#using-reusable-modules)
- [Using Personal Configurations (`Cfg`)](#using-personal-configurations-cfg)
- [Tool Configurations](#tool-configurations)
- [Shared Content Library (`_common`)](#shared-content-library-_common)
  - [Commands](#commands)
  - [Skills](#skills)
  - [Agents](#agents)
  - [Rules](#rules)
- [MCP Servers](#mcp-servers)
- [Voice & Browser](#voice--browser)
- [Optimization & Orchestration](#optimization--orchestration)
- [Custom Packages](#custom-packages)
- [CI & Pre-commit](#ci--pre-commit)
- [Project Structure](#project-structure)
- [Conventions](#conventions)
- [Commands](#commands-1)
- [Related Repositories](#related-repositories)
- [For AI Agents](#for-ai-agents)

______________________________________________________________________

## Overview

This repository provides reusable Nix home-manager modules and personal configurations for a complete AI development toolkit — declarative, reproducible, and platform-aware (Linux + macOS). It includes agentic coding assistants, LLM CLIs, MCP integrations, voice input via Talon, terminal multiplexers for agents, token-compression proxies, and a curated set of custom packages.

### Tool Catalog

| Category | Tools |
|----------|-------|
| **Agentic coding assistants** | Claude Code, Codex, GitHub Copilot CLI, OpenCode, Crush, Antigravity CLI, Pi, Hermes Agent, OpenClaw (aarch64-darwin) |
| **Companion tools** | `cliproxyapi-plus`, `ccusage`, `ccstatusline`, `gnhf` |
| **LLM CLI tools** | `aichat`, `fabric-ai` |
| **VCS tools** | `geminicommit`, `aicommit2`, `lumen` |
| **Workflow / SDD** | `openspec`, `openspecui`, `dagu`, `n8n`, `aven`, `bead` (bd), `Beads-Viewer` (bv), `mardi-gras` |
| **Orchestration** | `caveman`, `gascity` (gc) with the Rex runtime (`gc-runtime-rex`), `zeroshot` |
| **Multiplexers** | `kolu`, `herdr`, `gnhf` |
| **Browser automation** | `lightpanda`, `agent-browser`, `playwright-mcp` |
| **Cloud platforms** | `kaggle`, `huggingface_hub` (`hf`) |
| **Voice** | Talon + `talon-community`, Handy (darwin cask), Wispr Flow (Homebrew cask via home-manager-brew) |
| **Token optimization** | `headroom` proxy, `rtk` (Rust Token Killer), `ponytail` config |
| **Custom packages** | `wacli` (WhatsApp CLI), `discrawl` (Discord CLI), `zai` (Z.AI CLI), `lightpanda`, `spotify-library-mcp` and `spotify-mcp-server` (Spotify MCP) |

______________________________________________________________________

## Architecture

```mermaid
graph TD
    subgraph "flake.nix"
        F[Flake Entry]
    end

    F --> FP[flake/<br/>flake-parts modules]
    F --> MOD[modules/<br/>home-manager modules]
    F --> CFG[config/<br/>personal configurations]
    F --> PKG[pkgs/<br/>custom packages]

    FP --> FApps[apps.nix<br/>#ai shell]
    FP --> FChecks[checks.nix<br/>prek hooks]
    FP --> FDev[devshells.nix<br/>nixd, alejandra, nvfetcher]
    FP --> FFmt[formatters.nix<br/>treefmt-nix]
    FP --> FSand[sandnix.nix<br/>sandboxed claude]
    FP --> FAct[actions/<br/>CI workflows]

    MOD --> Mcodex[codex.nix]
    MOD --> Mcrush[crush.nix]
    MOD --> Mherdr[herdr.nix]
    MOD --> Mdagu[dagu.nix]
    MOD --> Mn8n[n8n.nix]
    MOD --> Mtalon[talon.nix]
    MOD --> Mghnf[ghnf.nix]

    CFG --> CHome[home/]
    CHome --> CSet[setup.nix]
    CHome --> CCoding[harnesses/]
    CHome --> CCli[cli/]
    CHome --> CCld[forge.nix]
    CHome --> CMcp[mcp.nix]
    CHome --> CAsst[persistent/]
    CHome --> CVoic[voice/]
    CHome --> CBrws[browser.nix]
    CHome --> CGui[gui.nix]
    CHome --> CMult[multiplexers.nix]
    CHome --> COpt[optimization/]
    CHome --> COrc[orchestration.nix]
    CHome --> CRvw[review.nix]
    CHome --> CTsk[tasks.nix]
    CHome --> CUsg[usage.nix]
    CHome --> CWfl[workflows.nix]

    CCoding --> CCom[_common/<br/>commands, skills,<br/>agents, rules]
    CCoding --> CClaud[claude/]
    CCoding --> CCodx[codex/]
    CCoding --> CCopi[copilot-cli/]
    CCoding --> COpen[opencode/]
    CCoding --> CCrush[crush/]
    CCoding --> CAnti[antigravity-cli/]
    CCoding --> CPi[pi/]

    PKG --> PCust[custom/<br/>discrawl, lightpanda, wacli, zai, zoetrope]
    PKG --> PDarw[darwin/<br/>Perplexity-bin]
    PKG --> PSrc[_sources/<br/>nvfetcher]

    style F fill:#1f6feb,stroke:#fff,color:#fff
    style CCoding fill:#2ea043,stroke:#fff,color:#fff
    style CCom fill:#bf8700,stroke:#fff,color:#fff
    style CHome fill:#6e40c9,stroke:#fff,color:#fff
    style PKG fill:#cf222e,stroke:#fff,color:#fff
```

The flake has four top-level trees, each auto-imported via `import-tree`:

| Tree | Purpose | Auto-import mechanism |
|------|---------|------------------------|
| `flake/` | flake-parts modules — apps, checks, devshells, formatters, CI | `inputs.import-tree ./flake` |
| `modules/` | Reusable home-manager modules exported via `flake.homeManagerModules.*` | `import-tree` in `modules/default.nix` |
| `config/` | Personal `Cfg` home configuration — one composable layer | `import-tree` + `homeManagerModules.default` |
| `pkgs/` | Custom packages re-exported via `packages.<system>` | Direct attribute set merge |

`config/home/harnesses/_common/` is a **pure-data library** — it holds shared commands/skills/agents/rules that each tool's `common.nix` generator renders into the tool's native format. Content edits happen once; metadata ripples to every tool.

______________________________________________________________________

## Quick Start

### Drop into a pre-built AI shell

```sh
nix run github:DivitMittal/ai-nixCfg#ai --impure
```

Spawns `$SHELL` with the full AI toolchain prepended to `PATH` — all agentic assistants, LLM CLIs, workflow tools, MCP binaries, and the headroom/rtk wrappers. Ephemeral: nothing is activated or written to your home directory.

`--impure` lets the app read `$USER`/`$HOME` from your environment so the configuration adapts to whoever runs it.

### Augment your current shell's `PATH`

```sh
nix shell github:DivitMittal/ai-nixCfg --impure
```

Same binaries, but you stay in your existing shell.

### Enter the dev shell

```sh
nix develop
```

Provides `nixd` (LSP), `alejandra` (formatter), `nvfetcher` (package source updater), and `apm-cli`. Includes a `pkgs-update` command that regenerates `pkgs/_sources/`.

______________________________________________________________________

## As a Flake Input

```nix
{
  inputs = {
    ai-nixCfg = {
      url = "github:DivitMittal/ai-nixCfg";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
```

### Available Substituters

Pre-configured in `flake.nix` (`nixConfig.extra-substituters`):

| Substituter | Purpose |
|-------------|---------|
| `cache.numtide.com` | `llm-agents.nix` packages |
| `pi.cachix.org` | `pi.nix` packages |
| `nix-community.cachix.org` | `home-manager` and community packages |

### Supported Systems

Pulled from `nix-systems/default` — Linux (`x86_64`, `aarch64`) + macOS (`x86_64`, `aarch64`). Note: OpenClaw and Hermes Agent bundles are **aarch64-darwin only**; other tools work cross-platform.

______________________________________________________________________

## Using Reusable Modules

Import individual home-manager modules into your configuration:

```nix
{ inputs, ... }: {
  imports = [
    inputs.ai-nixCfg.homeManagerModules.codex
    inputs.ai-nixCfg.homeManagerModules.crush
    inputs.ai-nixCfg.homeManagerModules.herdr
    inputs.ai-nixCfg.homeManagerModules.dagu
    inputs.ai-nixCfg.homeManagerModules.n8n
    inputs.ai-nixCfg.homeManagerModules.talon
    inputs.ai-nixCfg.homeManagerModules.ghnf
  ];
}
```

### Module Reference

| Module | What it configures |
|--------|--------------------|
| `default` | Imports every `modules/home/*.nix` — useful when consuming the full personal `Cfg` |
| `codex` | Skills & prompts management via `xdg.configFile` |
| `crush` | MCP servers, LSP, permissions, commands (typed submodules) |
| `herdr` | Terminal multiplexer for AI agents — panes, tabs, agent labels (alias `herdr`) |
| `dagu` | Dagu workflow engine: `config.yaml`, DAGs from Nix (`programs.dagu.dags`), launchd/systemd user service with an env file for secrets |
| `n8n` | Workflow automation with SQLite backend via pinned Bunx launcher |
| `talon` | Talon voice programming — `~/.talon` user dir, talon-community store link |
| `ghnf` | (re-export from upstream) |

______________________________________________________________________

## Using Personal Configurations (`Cfg`)

To import the full personal setup, use the `Cfg` module:

```nix
{ inputs, ... }: {
  imports = [inputs.ai-nixCfg.homeManagerModules.Cfg];
}
```

This composes `config/setup.nix`, which pulls in `import-tree ./home`, `homeManagerModules.default`, plus upstream modules:

```mermaid
graph LR
    Cfg[Cfg module] --> Setup[config/setup.nix]
    Setup --> IT[import-tree ./home]
    Setup --> UON[nix-openclaw<br/>homeManagerModules.openclaw]
    Setup --> UHA[hermes-agent-hm<br/>homeManagerModules.default]
    Setup --> UK[kolu<br/>homeManagerModules.default]
    Setup --> UP[pi-nix<br/>homeManagerModules.default]
    Setup --> MH[homeManagerModules.default<br/>all of modules/home]

    IT --> A[persistent/]
    IT --> B[browser.nix]
    IT --> C[forge.nix]
    IT --> Cd[harnesses/]
    IT --> Cl[cli/]
    IT --> G[gui.nix]
    IT --> M[mcp.nix]
    IT --> Mu[multiplexers.nix]
    IT --> O[orchestration.nix]
    IT --> Op[optimization/]
    IT --> Cpx[proxy/]
    IT --> R[review.nix]
    IT --> T[tasks.nix]
    IT --> U[usage.nix]
    IT --> V[voice/]
    IT --> W[workflows.nix]

    style Cfg fill:#1f6feb,stroke:#fff,color:#fff
    style Setup fill:#2ea043,stroke:#fff,color:#fff
```

Or import specific subsets by path:

```nix
{ inputs, ... }: {
  imports = [
    (inputs.ai-nixCfg + "/config/home/harnesses")        # Agentic assistants only
    (inputs.ai-nixCfg + "/config/home/cli")           # LLM CLI tools only
    (inputs.ai-nixCfg + "/config/home/forge.nix")      # ML/model forge CLIs only
    (inputs.ai-nixCfg + "/config/home/mcp.nix")        # Shared MCP servers only
    (inputs.ai-nixCfg + "/config/home/optimization")   # ponytail + caveman
    (inputs.ai-nixCfg + "/config/home/proxy")          # headroom + rtk + cliproxyapi
  ];
}
```

### What `Cfg` Includes

| Layer | Contents |
|-------|----------|
| **Coding assistants** | Claude Code, Codex, Copilot CLI, OpenCode, Crush, Antigravity CLI, Pi, plus commands/skills/agents/rules from `_common` |
| **Companion tools** | `cliproxyapi-plus`, `ccusage`, `ccstatusline`, `gnhf` |
| **LLM CLI tools** | `aichat` (OpenRouter model zoo), `fabric-ai` |
| **VCS tools** | `geminicommit`, `aicommit2`, `lumen` |
| **Workflow / SDD** | `openspec` + `openspecui`, `dagu` (user service, MCP at `/mcp`, `ci-watch` DAG: ntfy when default-branch CI turns red), `n8n` (on demand), `aven`, `bead` (bd), `Beads-Viewer` (bv), `mardi-gras` |
| **Orchestration** | `caveman`, `gascity` (gc) with the Rex runtime (`gc-runtime-rex`), `zeroshot` |
| **Multiplexers** | `kolu`, `herdr`, `gnhf` |
| **Browser** | `lightpanda`, `agent-browser`, `playwright-mcp` |
| **Cloud** | `kaggle`, `hf` (huggingface_hub CLI) |
| **Retrieval** | `ck`, `codegraph`, `dolt` |
| **Misc CLI** | `happy-coder`, `zai`, `mmx-cli` |
| **Voice (Darwin)** | Talon + talon-community, Handy cask, Wispr Flow Homebrew cask (gated by `aiNixCfg.voice.enable`) |
| **MCP servers** | `deepwiki`, `octocode`, `exa`, `playwright` |
| **Sandboxed app** | `claude-sandboxed` via `sandnix` (macOS: sandbox-exec, Linux: landrun) |

### Top-level Options

```nix
{
  aiNixCfg = {
    guiApps.enable = false;   # Disable GUI app casks (Antigravity, Perplexity, …)
    voice.enable = false;     # Skip Talon, Handy and Wispr Flow installation
  };
}
```

The standalone `nix run ...#ai` app sets both to `false` so it stays lean and needs no `brew-nix` overlay.

______________________________________________________________________

## Tool Configurations

Each tool under `config/home/harnesses/<tool>/` follows the same shape:

| File | Purpose |
|------|---------|
| `setup.nix` | Package installation + `programs.<tool>.enable` |
| `settings.nix` | Provider config, model defaults, TUI tweaks |
| `mcp.nix` | Tool-specific MCP server overrides |
| `permissions.nix` | (Claude/Crush) Allow/deny tool lists |
| `hooks.nix` | (Claude) Pre/Post-tool-use hooks |
| `tui.nix` | (Claude) Status line + theme |
| `plugins.nix` | (Claude) Plugin enablement |
| `common.nix` | Renders shared `_common/` library into the tool's native format |
| `providers.nix` | (OpenCode) Provider/model definitions |
| `lsp.nix`, `formatters.nix`, `themes/` | (OpenCode) LSP, formatter, theme bundles |

### Tool Configuration Matrix

| Tool | Settings | MCP | Permissions | Hooks | Plugins | TUI | Common Generator |
|------|----------|-----|-------------|-------|---------|-----|------------------|
| Claude Code | ✓ | ✓ | ✓ | ✓ (PreToolUse security, PostToolUse `nix fmt`) | ✓ (caveman) | ✓ (ccstatusline) | commands + skills + agents + rules |
| Codex | ✓ profiles (default/conservative/power) | ✓ | – | – | – | ✓ (animations) | prompts + skills |
| Copilot CLI | ✓ | ✓ | ✓ | – | – | ✓ (theme) | skills + agents |
| OpenCode | ✓ providers (Antigravity + Google) | ✓ | – | – | ✓ (`antigravity-auth`, `beads`, `pty`) | – | context (memory + rules) |
| Crush | ✓ | ✓ | ✓ | – | – | – | commands |
| Antigravity CLI | ✓ | ✓ | – | – | – | – | commands |
| Pi | ✓ | – | – | – | 14 extensions (bash-blacklist, codex-fast, fetch, lsp, plan-mode, …) | – | rules + skills + prompt templates |

### Claude Code Hooks

| Phase | Matcher | Action |
|-------|---------|--------|
| `PreToolUse` | `Bash` | Block `rm -rf` against dangerous paths; block `.env` access |
| `PreToolUse` | `Read\|Edit\|Write` | Block access to `.env` files (allow `.env.sample`) |
| `PostToolUse` | `Edit\|Write` | Auto-format `*.nix` files via `nix fmt` |

### Kimi Code CLI

Run `kimi` after activating Home Manager. The `kimi-code` harness uses the
flake's pinned `llm-agents` package. Under `~/.kimi-code/`, Home Manager
manages `AGENTS.md`, `mcp.json`, and individual skills. Shared commands and
agent prompts are skills, e.g. `/skill:command-commit`. Configure providers
and sign in locally. Kimi retains control of its TOML files and credentials.

### Codex Profiles

| Profile | Model | Approval | Sandbox | Notes |
|---------|-------|----------|---------|-------|
| `default` | built-in default | `on-request` | `workspace-write` | Standard daily use |
| `conservative` | built-in default | `untrusted` | `read-only` | Audit / review |
| `power` | built-in default (xhigh reasoning) | `on-failure` | `workspace-write` + network | Unattended autonomy |

### Codex background server

Home Manager installs the pinned Codex CLI from `config/home/harnesses/codex/setup.nix`.
This configuration enables `programs.codex.syncDaemon`, which syncs the managed
background server during activation when it is running and its version differs
from the CLI.
Start Codex from your profile to set up a background server on a fresh install.
An update can interrupt active or queued Codex chats. Set
`programs.codex.syncDaemon = lib.mkForce false;` in your host configuration
to manage the daemon separately.

To upgrade, update the version and platform archive hashes in `setup.nix`,
then activate your Home Manager configuration and launch `codex` from your
profile. Check the CLI and background server versions with
`codex app-server daemon version`.

### Codex pets

ChatGPT desktop is disabled in favor of the web version. Custom Codex terminal
pets are managed locally and do not require the desktop app.

Custom terminal pets are declared with `programs.codex.pets`:

```nix
programs.codex = {
  pets.pico = {
    displayName = "Pico";
    description = "My companion";
    spritesheet = ./pets/pico.png;
  };
  settings.tui.pet = "custom:pico";
};
```

Home Manager installs the generated manifest and image under `CODEX_HOME/pets`.
Pico's original v2 sprite sheet is tracked in
`config/home/harnesses/codex/pets/pico.png`, so rebuilding never depends on Downloads.
The module accepts 1536×1872 v1 and 1536×2288 v2 sheets. Codex CLI 0.171.0
requires nine rows; the build keeps those animation rows and omits v2's two
look-direction rows from the CLI copy, preserving the original source.
After activating Home Manager, restart Codex or select **Pico** with `/pets`.
Terminal graphics support is required; see the
[official pet documentation](https://learn.chatgpt.com/docs/pets).

### Pi Coding-Agent Extensions

TypeScript Pi (`pi`) is off by default. Set `programs.pi.coding-agent.enable = true;`
in your Home Manager config to enable it without opting into the other archived
tools. The wrapper loads `pi-grok` v0.13.1 automatically. In Pi, run `/login`,
choose **Use a subscription → xAI (SuperGrok Subscription)**, and then run
`/model xai-oauth/grok-4.7`. This integration does not change `pi-rust`.

| Extension | Purpose |
|-----------|---------|
| `pi-grok` | xAI SuperGrok subscription login and model discovery |
| `fetch` | URL → markdown extraction (Mozilla Readability, jsdom, turndown, unpdf) |
| `bash-blacklist` | Block dangerous shell commands |
| `codex-fast.ts` | Optimized Codex prompt construction |
| `continue-turn` | Continue a paused turn after manual edit |
| `explorer-mode` | Read-only exploration mode |
| `ext-dev.ts` | Extension authoring toolkit |
| `git-diff` | Git diff integration |
| `lsp` | LSP-aware completions/refactors |
| `plan-mode` | Plan-then-execute workflow |
| `post-edit` | Post-edit hooks |
| `question.ts` | Structured user Q&A |
| `reload-shortcut` | Hot-reload extensions |
| `systemprompt.ts` | System prompt customization |
| `tmux-mirror` | tmux buffer mirroring |
| `tps-tracker.ts` | Tokens-per-second tracker |
| `web-search` | Web search fallback |

The other extensions are pinned to upstream `kissgyorgy/coding-agents` rev `4d8c448033ca332b55e79de4cbd0737da5c5cfda`. Update by bumping rev + re-running `nix build` to refresh hashes.

### OpenCode Providers

| Provider | Models |
|----------|--------|
| `google` | Gemini 3 Pro (Antigravity), Gemini 3 Flash, Gemini 2.5 Pro/Flash, Gemini 3 Flash/Pro Preview, Claude Sonnet 4.5/4.6 + Thinking, Claude Opus 4.5/4.6 + Thinking |
| `opencode` (default) | Standard OpenCode model zoo |

The Antigravity provider exposes Claude and Gemini models via the Antigravity backend (no separate Google Cloud project required).

______________________________________________________________________

## Shared Content Library (`_common`)

`config/home/harnesses/_common/` holds shared commands, skills, agents, and rules as pure data. Each tool's `common.nix` consumes this library and renders content into the tool's native format (YAML frontmatter for Claude/Crush/Copilot, prompts for Codex, skill files for Pi, etc.).

```mermaid
graph LR
    subgraph _common["_common/ (pure data)"]
        CMD[commands/*.md]
        SKL[skills/*.md]
        AGT[agents/*.md]
        RUL[rules/*.md]
        META[metadata defaults<br/>commandMeta, skillMeta,<br/>agentMeta, ruleNames]
    end

    subgraph "tool generators (common.nix)"
        TC[claude/common.nix<br/>YAML frontmatter + context]
        TX[codex/common.nix<br/>prompts + skills]
        TP[copilot-cli/common.nix<br/>skills + agents]
        TO[opencode/common.nix<br/>context only]
        TA[antigravity-cli/common.nix<br/>commands → global skills]
        TI[pi/common.nix<br/>rules + skills + prompts]
        TR[crush/common.nix<br/>commands + instructions]
    end

    CMD --> META
    SKL --> META
    AGT --> META
    RUL --> META

    META --> TC
    META --> TX
    META --> TP
    META --> TO
    META --> TA
    META --> TI
    META --> TR

    style _common fill:#bf8700,stroke:#fff,color:#fff
    style META fill:#6e40c9,stroke:#fff,color:#fff
```

Edits to a common markdown file propagate to every tool automatically on the next `home-manager switch`.

### Commands

Reusable slash commands. Body is tool-agnostic; metadata in `_common/commands/default.nix` adds per-tool fields (`allowed-tools` for Claude/Crush, `tools` for Copilot, `argument-hint` for Codex).

| Command | Description | Argument hint |
|---------|-------------|---------------|
| `build` | Build the project | – |
| `changelog` | Update `CHANGELOG.md` | `[version]` |
| `clean` | Clean build artifacts and caches | – |
| `commit` | Create atomic Conventional Commits (`type(scope): description`) | `[message-hint]` |
| `doc` | Generate or improve documentation | `<file-or-symbol>` |
| `explain` | Explain code in detail | `<file-or-symbol>` |
| `fix-issue` | Fix a GitHub issue end-to-end | `<issue-number>` |
| `human-code-refactor` | Refactor to remove AI/LLM telltale patterns | `<file-or-symbol>` |
| `pr` | Create a pull request with description | `[title]` |
| `refactor` | Refactor while preserving behavior | `<file-or-symbol>` |
| `review` | Review code for issues | `[file-or-path]` |
| `test` | Run project tests | – |

### Skills

Tool-agnostic deep-knowledge documents. Loaded on-demand by the agent.

| Skill | Description | Domain |
|-------|-------------|--------|
| `nix-flakes` | Deep knowledge of Nix flakes — `flake.nix`, inputs, outputs, `follows`, `flake-parts` | `nix/flakes` |
| `home-manager-modules` | Home Manager module patterns — typed options, `mkIf`, `cfg.enable` gating | `nix/home-manager` |
| `conventional-commits` | Conventional Commits format — `type(scope): description` | `git/commits` |
| `aven` | Operating the `aven` task manager — find, create and update tasks, leave handoff notes (upstream `src/skill.md`) | `tasks` |

### Agents

Predefined subagent personas, rendered with tool-appropriate metadata.

| Agent | Model | Tools | When to use |
|-------|-------|-------|-------------|
| `code-reviewer` | Sonnet | Read, Grep, Glob | Proactively for code reviews and PR analysis |
| `nix-expert` | Sonnet | Read, Write, Edit, Grep, Glob, Bash | MUST BE USED for Nix/NixOS configuration, flakes, and derivations |
| `security-auditor` | Opus | Read, Grep, Glob | MUST BE USED for security reviews and vulnerability assessment |
| `test-writer` | Sonnet | Read, Write, Edit, Grep, Bash | When writing or improving tests |

### Rules

Always-on instructions loaded into every agent's system prompt via `context = memoryInstruction + "\n\n" + combinedRules`.

| Rule | Covers |
|------|--------|
| `git-workflow` | Conventional Commits format, atomic commits, `nix fmt` before commit, `nix flake check` for Nix projects |
| `security` | No committed secrets (use agenix/ragenix), parameterized queries, allowlists over denylists, `.env` ignored |
| `documentation` | Comments explain "why", docs kept current, README sections for purpose/install/usage/config |
| `code-quality` | Pure functions over side effects, small focused functions, max 3-4 nesting, explicit error handling |

______________________________________________________________________

## MCP Servers

Defined in `config/home/mcp.nix` and applied via `programs.mcp.servers`. Toggleable per-tool via each `harnesses/<tool>/mcp.nix`.

| Server | Type | Source | Purpose |
|--------|------|--------|---------|
| `deepwiki` | HTTP | `https://mcp.deepwiki.com/mcp` | AI-powered repo documentation |
| `octocode` | stdio | `bun x octocode-mcp@latest` | Code research agent (local + GitHub + npm) |
| `exa` | stdio | `bun x exa-mcp-server` | Neural web search |
| `playwright` | stdio | `bun x @playwright/mcp` | Browser automation |

Messaging tools are installed as launchers by `config/home/messaging.nix`, without automatic MCP registration. After configuring an account, register the desired launcher with your agent. `wacli` is a WhatsApp CLI, not an MCP server.

> **Optional servers** (commented in `mcp.nix`): `headroom`, `cognee` (knowledge graph memory), `sequential-thinking`, `filesystem`, `memory`, `markitdown`. Uncomment to enable.

### Per-Tool MCP Configuration

| Tool | MCP file | Notes |
|------|----------|-------|
| Claude Code | `claude/mcp.nix` | `enableMcpIntegration = true`, `enableAllProjectMcpServers = true` |
| Codex | `codex/mcp.nix` | Inherits global servers |
| Copilot CLI | `copilot-cli/mcp.nix` | Per-server MCP entries |
| Crush | `crush/mcp.nix` | Native MCP |
| OpenCode | `opencode/mcp.nix` | Native MCP via `mcp` block |
| Antigravity CLI | `antigravity-cli/mcp.nix` | Native MCP |

______________________________________________________________________

## Voice & Browser

### Voice (`config/home/voice/default.nix`)

Voice input via Talon — declarative, cross-platform (Linux + Darwin), with optional macOS app installation.

```mermaid
graph LR
    V[aiNixCfg.voice] --> E{enable?}
    E -->|true| Talon[programs.talon]
    E -->|true| Darwin{Darwin?}
    Darwin -->|yes + installDarwinApps| HN[brewCasks.handy]
    Darwin -->|yes + installDarwinApps + homebrew module| WF[homebrew.casks wispr-flow]
    Darwin -->|yes + installDarwinApps| TA[brewCasks.talon → programs.talon.package]
    Talon --> TC{enableTalonCommunity?}
    TC -->|true| TL[talon-community store link]

    style V fill:#1f6feb,stroke:#fff,color:#fff
```

| Option | Default | Purpose |
|--------|---------|---------|
| `aiNixCfg.voice.enable` | `true` | Master switch |
| `aiNixCfg.voice.installDarwinApps` | `pkgs.stdenv.isDarwin` | Install Handy and Talon.app via brew-nix casks (needs `pkgs.brewCasks`), plus Wispr Flow via `homebrew.casks` (needs home-manager-brew imported by the host) |
| `aiNixCfg.voice.enableTalonCommunity` | `true` | Link `talonhub/community` (read-only, from the Nix store) into `~/.talon/user/community` |

The Talon cask downloads an unversioned `latest` DMG, so `voice/default.nix` pins its hash. When upstream ships a new release the build fails on a hash mismatch; refresh it with `nix store prefetch-file https://talonvoice.com/dl/latest/talon-mac.dmg`.

`programs.talon.files."custom/custom.talon"` carries a personal `.talon` script in `voice/talon/`.

### Browser (`config/home/browser.nix`)

| Tool | Source | Purpose |
|------|--------|---------|
| `lightpanda` | `customPkgs.lightpanda` | Headless browser built for AI (Zig) |
| `agent-browser` | Upstream Nix package on Linux; `bun x` on Darwin | Browser automation CLI for agents |
| `terminal-browser` | `customPkgs.terminal-browser` (Darwin) | Real Chromium browser rendered inside the terminal (kitty graphics) |
| `playwright-mcp` | `bun x @playwright/mcp` | Playwright-driven MCP server |

`LIGHTPANDA_DISABLE_TELEMETRY=true` is set as a session variable to opt out of usage telemetry.

[agent-browser](https://github.com/vercel-labs/agent-browser) provides an agent-facing CLI with accessibility snapshots and element references. It uses Chrome by default for full browser fidelity. [Lightpanda](https://github.com/lightpanda-io/browser) provides a lightweight browser engine for extraction and automation. Its upstream performance figures compare it with Chrome, rather than with the agent-browser CLI.

Current agent-browser releases can also [use Lightpanda as their engine](https://agent-browser.dev/engines/lightpanda): `agent-browser --engine lightpanda open example.com`. This mode lacks Chrome extensions, persistent profiles, and storage-state support; screenshot support depends on Lightpanda's CDP implementation. Availability depends on the installed agent-browser version.

### Amazon orders (`config/home/cli/amazon-orders.nix`)

[amazon-orders](https://github.com/alexdlaird/amazon-orders) provides a CLI for Amazon order history, line items, and transactions. Import this module with the repository's `customLib` argument, or use the full configuration, to install the `amazon-orders` wrapper. It runs through `uv`, downloading the Python package on first use; its dependencies are resolved at runtime rather than pinned in `flake.lock`.

Run `amazon-orders --help` to inspect commands and `amazon-orders login` to establish a session interactively. Authentication and session data stay in the tool's runtime configuration.

______________________________________________________________________

## Optimization & Orchestration

### Token Optimization (`config/home/optimization/`)

```mermaid
graph LR
    subgraph "Optimization Stack"
        User[User] -->|hr-claude, hr-codex, …| Wrap[headroom wrap]
        Wrap --> Proxy[headroom proxy<br/>:8787]
        Proxy --> Compress[Compress tool output<br/>HEADROOM_MODE=token]
        Proxy --> Context[Inject context<br/>HEADROOM_CONTEXT_TOOL=rtk]
        Context --> Rtk[rtk — Rust Token Killer]
        Proxy --> Agent[Claude / Codex /<br/>OpenCode / Copilot / OpenClaw]
    end

    style Proxy fill:#bf8700,stroke:#fff,color:#fff
    style Rtk fill:#cf222e,stroke:#fff,color:#fff
```

| File | Component | Role |
|------|-----------|------|
| `proxy/headroom.nix` | `headroom` proxy + shell aliases | Per-agent proxy with `token` mode + `rtk` context tool |
| `proxy/rtk.nix` | `rtk` CLI | Rust Token Killer, compresses command output 60–90% |
| `optimization/ponytail.nix` | `~/.config/ponytail/config.json` | Lazy senior-dev plugin — enforces decision ladder |
| `optimization/caveman.nix` | `caveman` CLI (`bun x`) | Token-compression skill/plugin installer |

#### Headroom Shell Aliases

```sh
hr-claude    # headroom wrap claude
hr-codex     # headroom wrap codex
hr-opencode  # headroom wrap opencode
hr-copilot   # headroom wrap copilot
hr-openclaw  # headroom wrap openclaw
hr-proxy     # run proxy standalone on :8787
hr-learn     # headroom learn --apply
hr-stats     # headroom perf
hr-check     # headroom doctor
```

#### Headroom Environment Defaults

| Variable | Default | Notes |
|----------|---------|-------|
| `HEADROOM_PORT` | `8787` | Proxy listen port |
| `HEADROOM_HOST` | `127.0.0.1` | Bind address |
| `HEADROOM_MODE` | `token` | Compression mode |
| `HEADROOM_TELEMETRY` | `off` | No telemetry |
| `HEADROOM_OUTPUT_SHAPER` | `1` | Enabled |
| `HEADROOM_CONTEXT_TOOL` | `rtk` | Use rtk for context |
| `HEADROOM_UPDATE_CHECK` | `off` | No update checks |

### Multiplexers (`config/home/multiplexers.nix`)

| Tool | Source | Purpose |
|------|--------|---------|
| `herdr` | `programs.herdr` (terminal multiplexer) | Pane/tab/workspace orchestration for agents; `ctrl+a` prefix |
| `kolu` | `services.kolu` (Juspay kolu) | Agent sandboxing / coordination |

Herdr keybindings:

| Action | Binding |
|--------|---------|
| Previous/next tab | `alt+left` / `alt+right` |
| Previous/next workspace | `alt+up` / `alt+down` |
| Switch workspace | `prefix+shift+1..9` |
| Focus pane | `ctrl+arrows` |
| Cycle panes | `ctrl+tab` / `ctrl+shift+tab` |
| Focus agent | `alt+1..9` |

### Orchestration (`config/home/orchestration.nix`)

| Tool | Install | Purpose |
|------|---------|---------|
| `caveman` | `bun x github:JuliusBrussee/caveman` | Token-compression skill/plugin installer |
| `gascity` | `customPkgs.gascity` (binary `gc`; not on x86_64-darwin) | Gas City orchestration-builder SDK for multi-agent coding workflows |
| `gc-runtime-rex` | `customPkgs.gc-runtime-rex`, linked into the pack's cache | Gas City runtime provider: agent sessions as native Rex panes ([rex-gascity](https://github.com/docbobo/rex-gascity)); import the pack per city with `gc import add https://github.com/docbobo/rex-gascity//pack --name rex --version <same version>` |
| `zeroshot` | `bun x @the-open-engine/zeroshot` | Zero-shot orchestration |
| `mardi-gras` | `customPkgs.mardi-gras` (binary `mg`) | Beads issue-tracker TUI, parade-style |
| `gnhf` | `programs.gnhf` | Conventional-Commits-preset auto-commit helper |
| `openspec` | `uvx @fission-ai/openspec@latest` | Spec-driven development CLI |
| `openspecui` | `customPkgs.openspecui` | Spec browser UI |

### Tasks (`config/home/tasks.nix`)

| Tool | Purpose |
|------|---------|
| `aven` | Local-first task manager: TUI for you, CLI + `aven` skill for agents (MCP via `aven mcp`, registered per client) |
| `bead` (`bd`) | Memory system / issue tracker |
| `Beads-Viewer` (`bv`) | Beads graph-aware TUI |

### Review (`config/home/review.nix`)

| Tool | Purpose |
|------|---------|
| `lumen` | AI-assisted git review, diff, and commit helper |

### CLIProxyAPI(Plus) (`config/home/proxy/cliproxyapi/`, `modules/home/cliproxyapi.nix`)

One LAN-wide `cli-proxy-api-plus` runs on T3 (`http://192.168.2.8:8317`,
infra-nixCfg `hosts/nixos/T3/cliproxyapi.nix`). It holds every OAuth account
(codex, antigravity, copilot, kiro, kimi, qwen, xai, ...) and every API-key
provider, behind one Anthropic- and OpenAI-compatible endpoint. Provider keys
live on T3 in `/var/lib/cliproxyapi/secrets/<provider-name>-api-key` and are
merged in at service start, never in git.

Every home config sets `programs.cliproxyapi.remote`, so clients point at T3
and no local service runs. Unset `remote.url` to go back to a local
`127.0.0.1:8317` service (launchd agent on Darwin, systemd user unit on Linux).

The proxy is never a default backend. No global `OPENAI_*`/`ANTHROPIC_*`
variables are set and Claude Code's settings are untouched, so every tool keeps
its own login when T3 is down. Clients are opt-in under
`programs.cliproxyapi.clients`:

| Option | Effect | Default here |
|--------|--------|--------------|
| `clients.openai` | exports the key as `CLIPROXY_API_KEY` for harnesses with a named `cliproxy` provider (jcode, Pi, pi-rust, zerostack, Hermes) | on |
| `clients.claudeCode` | installs `claude-proxy`, a wrapper that runs Claude Code against the proxy; plain `claude` uses your subscription | on |
| `clients.codex` | adds a `cliproxy` model provider and `proxy` profile; use `codex -p proxy` | on |

`config/home/proxy/cliproxyapi/harnesses.nix` wires the named providers and
pins Claude Code's model tiers for `claude-proxy`. Cursor and Antigravity CLI
have no base-URL override.

Jcode gets named profiles from `programs.jcode.providers`
(`config/home/harnesses/jcode/setup.nix`): only `cliproxy` (T3), with no
pinned/default models. Lappkart's unique aliases and any configured Proxion
models are served by T3, not separate Jcode profiles. Use
`jcode --provider-profile cliproxy -m <model>` or `/model`. The personal
profile enables `programs.jcode.manageProviders`: activation replaces the
providers table, removing stale profiles and model defaults while preserving
unrelated UI/runtime settings. Keys
go in `provider-<name>.env` under Jcode's config dir
(`~/Library/Application Support/jcode` on Darwin, `~/.config/jcode` on Linux)
as `JCODE_PROVIDER_<NAME>_API_KEY=...`. Activation only creates missing
placeholders and never truncates an existing key file.

Add OAuth accounts on T3 with the binary's login flags (e.g.
`cli-proxy-api-plus -config /var/lib/cliproxyapi/config.yaml -codex-login`) or
the dashboard at `http://192.168.2.8:8317/management.html`.

### Usage (`config/home/usage.nix`)

Currently exposes `ccusage` for Claude Code usage tracking via `ai-nixCfg.inputs.ccusage`.

______________________________________________________________________

## Custom Packages

Defined under `pkgs/` and re-exported via `packages.<system>`:

```mermaid
graph TD
    P["packages per system"] --> Cust["customPkgs<br/>(cross-platform)"]
    P --> Darw["darwinPkgs<br/>aarch64-darwin only"]
    P --> Llm["llm-agents.nix<br/>apm, beads, beads-viewer,<br/>beads-cli, ck, codegraph,<br/>crush, dolt, gascity,<br/>happy-coder, mardi-gras,<br/>openspecui, rtk, …"]
    P --> Stp["nix-steipete-tools<br/>aarch64-darwin:<br/>summarize, gogcli, openclaw"]

    Cust --> Wacli["wacli<br/>(WhatsApp CLI, Go)"]
    Cust --> Panda["lightpanda<br/>(headless browser, Rust)"]
    Cust --> Zai["zai<br/>(Z.AI CLI)"]

    Darw --> Perp["Perplexity-bin"]

    style P fill:#1f6feb,stroke:#fff,color:#fff
    style Cust fill:#2ea043,stroke:#fff,color:#fff
    style Darw fill:#bf8700,stroke:#fff,color:#fff
```

### `pkgs/custom/`

| Package | Description | Source |
|---------|-------------|--------|
| `aven` | Local-first task manager for people and coding agents (prebuilt) | `pkgs/custom/aven/package.nix` (nvfetcher) |
| `wacli` | WhatsApp CLI with local sync and search (prebuilt) | `pkgs/custom/wacli/package.nix` (nvfetcher) |
| `discrawl` | Discord CLI with local SQLite archive (prebuilt) | `pkgs/custom/discrawl/package.nix` (nvfetcher) |
| `spotify-library-mcp` | Spotify playlist curation MCP server and CLI (Node) | `pkgs/custom/spotify-library-mcp/package.nix` (nvfetcher) |
| `lightpanda` | Headless browser built for AI automation (Rust) | `pkgs/custom/lightpanda/package.nix` (nvfetcher) |
| `zai` | Z.AI CLI for GLM models | `pkgs/custom/zai/package.nix` (nvfetcher) |
| `higgsfield-cli` | Higgsfield AI image/video CLI as `higgsfield`/`higgs` (prebuilt; `hf` dropped to avoid clashing with Hugging Face) | `pkgs/custom/higgsfield-cli/package.nix` (nvfetcher) |
| `higgsfield-skills` | Higgsfield skills as a Claude Code marketplace, with the hosted MCP server bundled into the plugin | `pkgs/custom/higgsfield-skills/package.nix` (nvfetcher) |
| `elevenlabs-cli` | ElevenLabs API CLI (`elevenlabs`: agents, speech, music, dubbing); telemetry off by default | `pkgs/custom/elevenlabs-cli/package.nix` (nvfetcher) |
| `elevenlabs-skills` | ElevenLabs agent skills (not enabled globally); hosted MCP config bundled as `mcp.json` | `pkgs/custom/elevenlabs-skills/package.nix` (nvfetcher) |
| `gflow-cli` | Google Flow MCP server and CLI (`gflow`/`gflow-cli`/`flow`: Veo 3.1 / Omni video, Nano Banana images); `chain` + `tts` extras, telemetry and update check off | `pkgs/custom/gflow-cli/package.nix` (nvfetcher, PyPI via uv) |
| `gflow-skills` | gflow-cli skills (`gflow-cli`, `video-production`) as a Claude Code marketplace (not enabled globally; MCP can spend Flow credits) | `pkgs/custom/gflow-skills/package.nix` (nvfetcher) |
| `flow-music-mcp` | Google Flow Music (Lyria) MCP server and CLI (`serve`, `login`, `status`, `doctor`); prebuilt single binary, MCP registered per client (not global) | `pkgs/custom/flow-music-mcp/package.nix` (nvfetcher) |
| `gc-runtime-rex` | Gas City runtime provider for Rex panes (prebuilt) | `pkgs/custom/gc-runtime-rex/package.nix` (nvfetcher) |

### `pkgs/darwin/`

| Package | Description | Source |
|---------|-------------|--------|
| `Perplexity-bin` | Perplexity desktop app | `pkgs/darwin/Perplexity-bin/package.nix` |

### Re-exported from `llm-agents.nix`

| Package | Purpose |
|---------|---------|
| `apm` | AI Package Manager (CLI) |
| `beads` (`bd`) | Memory system / issue tracker |
| `beads-viewer` (`bv`) | Beads graph-aware TUI |
| `mardi-gras` (`mg`) | Beads parade-style TUI |
| `ck` | Local-first semantic + hybrid BM25 search |
| `codegraph` | Semantic code intelligence for AI agents |
| `crush` | Charmbracelet Crush coding assistant |
| `dolt` | Git-style relational database |
| `gascity` (`gc`) | Gas City orchestration-builder SDK |
| `happy-coder` | Mobile/web client for Codex & Claude Code (`happy`, `happy-mcp`) |
| `openspecui` | OpenSpec browser UI |
| `rtk` | Rust Token Killer — CLI output compressor |
| `claude-code` | Claude Code CLI |
| `ccstatusline` | Claude Code status line |
| `ccusage` | Claude Code usage tracker |
| `hermes-agent` | Hermes Agent (Python) |
| `openclaw`, `summarize`, `gogcli` | (aarch64-darwin only) |

### Updating Sources

```sh
nix develop
pkgs-update   # regenerates pkgs/_sources/
```

Never edit `pkgs/_sources/` by hand — it's regenerated by `nvfetcher`.

### Using Custom Packages

```nix
{ inputs, pkgs, ... }: {
  home.packages = [
    inputs.ai-nixCfg.packages.${pkgs.system}.wacli
    inputs.ai-nixCfg.packages.${pkgs.system}.lightpanda
    inputs.ai-nixCfg.packages.${pkgs.system}.zai
  ];
}
```

______________________________________________________________________

## CI & Pre-commit

### CI Workflows

Generated via `nix run .#render-workflows` — do **not** hand-edit `.github/workflows/*.yml`.

```mermaid
graph TD
    subgraph "Triggers"
        Push[push to main<br/>flake.nix/lock/flake/**]
        PR[Pull request]
        Schedule[Schedule<br/>weekly Sunday 00:00]
        Manual[workflow_dispatch]
    end

    subgraph "Jobs"
        FC[flake-check<br/>nix -vL flake check<br/>--impure --all-systems --no-build]
        FLU[flake-lock-update<br/>DeterminateSystems/update-flake-lock<br/>+ auto PR]
    end

    Push --> FC
    PR --> FC
    Manual --> FC

    Schedule --> FLU
    Manual --> FLU

    FC --> Cache1[Magic Nix Cache]
    FLU --> Cache1

    style FC fill:#2ea043,stroke:#fff,color:#fff
    style FLU fill:#1f6feb,stroke:#fff,color:#fff
```

| Workflow | Triggers | Job |
|----------|----------|-----|
| `flake-check.yml` | push, pull_request, manual | `nix -vL flake check --impure --all-systems --no-build` |
| `flake-lock-update.yml` | weekly cron (`0 0 * * 0`), manual | `DeterminateSystems/update-flake-lock@main` (opens PR) |

Pre-commit hooks (`.pre-commit-config.yaml`) also run in CI via `actions-nix`.

### Pre-commit Hooks

Configured via `git-hooks` flake module in `flake/checks.nix`:

| Hook | Purpose |
|------|---------|
| `treefmt` | Nix formatting (disabled — handled by `nix fmt`) |
| `trim-trailing-whitespace` | Strip trailing whitespace |
| `mixed-line-endings` | Enforce LF endings (disabled by default) |
| `mdformat` | Markdown formatting (excludes `.apm/`) |
| `check-added-large-files` | Block large binary additions (images excluded) |
| `check-case-conflicts` | Filesystem case-collision guard |
| `check-executables-have-shebangs` | All executables start with `#!` |
| `check-shebang-scripts-are-executable` | All scripts with shebangs are executable |
| `fix-byte-order-marker` | Strip UTF-8 BOM |
| `check-merge-conflicts` | Block unresolved merge-conflict markers |
| `detect-private-keys` | Block committed SSH / PGP keys |

### Formatters (`flake/formatters.nix`)

| Formatter | Purpose |
|-----------|---------|
| `alejandra` | Nix formatter |
| `deadnix` | Remove unused Nix bindings |
| `statix` | Nix linter |

Run `nix fmt` to format all Nix files. `.github/*` is excluded (generated).

______________________________________________________________________

## Project Structure

```
.
├── flake.nix                   # Main flake entry point
├── flake/                      # flake-parts module definitions
│   ├── apps.nix                # #ai shell app (PATH-augmented interactive shell)
│   ├── checks.nix              # Prek/pre-commit hooks
│   ├── devshells.nix           # Dev shell (nixd, alejandra, nvfetcher, apm-cli)
│   ├── formatters.nix          # Code formatters (treefmt-nix)
│   ├── sandnix.nix             # Sandboxed claude-code wrapper
│   ├── AGENTS.md               # Flake-level agent context
│   └── actions/                # GitHub Actions workflow definitions
│       ├── common.nix          # Shared workflow fragments
│       ├── flake-check.nix     # flake-check.yml
│       └── flake-lock-update.nix # flake-lock-update.yml
│
├── modules/                    # Home-manager modules (reusable)
│   ├── default.nix             # Exports: codex, crush, dagu, herdr, n8n, talon, ghnf
│   └── home/
│       ├── codex.nix           # Skills + prompts
│       ├── crush.nix           # MCP/LSP/permissions/commands
│       ├── dagu.nix            # Dagu workflow engine
│       ├── ghnf.nix            # gnhf auto-committer
│       ├── herdr.nix           # Terminal multiplexer for agents
│       ├── n8n.nix             # n8n workflow automation
│       └── talon.nix           # Talon voice programming
│
├── config/                     # Personal home-manager configuration
│   ├── default.nix             # Exports: Cfg, default
│   ├── setup.nix               # Composes config/home/ + upstream modules
│   └── home/
│       ├── harnesses/          # Agentic coding harnesses
│       │   ├── _common/        # Pure data library
│       │   │   ├── commands/   # 12 reusable commands
│       │   │   ├── skills/     # 3 skills
│       │   │   ├── agents/     # 4 agents
│       │   │   ├── rules/      # 4 rules
│       │   │   ├── lib.nix     # Shared helpers (mkYamlFrontmatter, memoryInstruction)
│       │   │   └── default.nix # Library entry point
│       │   ├── claude/         # Claude Code setup, hooks, TUI, permissions, plugins
│       │   ├── codex/          # Codex profiles, settings, prompts, skills
│       │   ├── copilot-cli/    # Copilot CLI settings, permissions, skills, agents
│       │   ├── opencode/       # Providers, themes, formatters, LSP, plugins
│       │   ├── crush/          # Crush settings, MCP, LSP, permissions
│       │   ├── antigravity-cli/# Antigravity CLI settings + global skills
│       │   ├── pi/             # Pi coding agent, pi-rust, pi-durable + 14 extensions
│       │   └── misc.nix        # Misc CLI tools (happy-coder, zai, mmx-cli, zoetrope)
│       ├── persistent/         # Persistent (always-on) harnesses
│       │   ├── hermes-agent/   # Hermes Agent setup
│       │   └── openclaw/       # OpenClaw setup (aarch64-darwin)
│       ├── cli/                # LLM CLI tools
│       │   ├── aichat.nix      # Multi-provider LLM client (OpenRouter zoo)
│       │   ├── fabric.nix      # Pattern-based AI workflows
│       │   ├── vcs.nix         # geminicommit, aicommit2
│       │   ├── retrival.nix    # ck, codegraph, dolt
│       │   ├── higgsfield.nix  # Higgsfield CLI + opt-in Claude plugin (skills + MCP)
│       │   ├── elevenlabs.nix  # ElevenLabs CLI + opt-in skills (hosted MCP not global)
│       │   ├── gflow.nix       # Google Flow CLI + opt-in Claude plugin (skills + MCP)
│       │   └── flow-music.nix  # Google Flow Music (Lyria) MCP server (registered per client)
│       ├── optimization/       # Token optimization plugins
│       │   ├── ponytail.nix    # Ponytail plugin config
│       │   └── caveman.nix     # caveman CLI
│       ├── proxy/              # Proxies between agents and models/tools
│       │   ├── headroom.nix    # headroom proxy + shell aliases
│       │   ├── rtk.nix         # rtk CLI output proxy
│       │   └── cliproxyapi/    # CLIProxyAPI(Plus) settings
│       ├── multiplexers.nix    # herdr + kolu
│       ├── orchestration.nix   # gascity + Rex runtime, zeroshot, mardi-gras
│       ├── tasks.nix           # aven, bead (bd), Beads-Viewer (bv)
│       ├── review.nix          # lumen
│       ├── usage.nix           # ccusage
│       ├── workflows.nix       # dagu, n8n, gnhf, openspec, openspecui, …
│       ├── forge.nix           # kaggle, hf
│       ├── mcp.nix             # Shared MCP servers (deepwiki, octocode, exa)
│       ├── browser.nix         # lightpanda, agent-browser, terminal-browser, playwright-mcp
│       ├── gui.nix             # GUI casks (Antigravity, Perplexity, t3-code)
│       └── voice/              # Talon + Handy (Darwin)
│
├── pkgs/                       # Custom package definitions
│   ├── default.nix             # Re-exports all packages per system
│   ├── custom/
│   │   ├── default.nix
│   │   ├── wacli/              # WhatsApp CLI (prebuilt)
│   │   ├── lightpanda/         # Headless browser (Rust)
│   │   └── zai/                # Z.AI CLI
│   ├── darwin/
│   │   ├── default.nix
│   │   └── Perplexity-bin/     # Perplexity desktop app
│   ├── _sources/               # Generated by nvfetcher — never edit manually
│   └── nvfetcher.toml          # nvfetcher source definitions
│
├── .github/workflows/          # Auto-generated — render via `nix run .#render-workflows`
├── .claude/                    # Claude Code project config (rules, agents, skills)
├── apm.yml                     # AI Package Manager config (serena, nixos MCP)
├── apm.lock.yaml
├── .envrc                      # nix-direnv auto-activation
├── .pre-commit-config.yaml     # Symlink to git-hooks-managed config
├── .editorconfig               # UTF-8, LF, 2-space indent
└── AGENTS.md                   # AI agent instructions (project context)
```

______________________________________________________________________

## Conventions

### Nix Style

| Rule | Pattern |
|------|---------|
| **Module header** | `{ config, lib, pkgs, ... }: let inherit (lib) mkIf mkOption types; cfg = config.programs.<name>; in { options = {...}; config = mkIf cfg.enable {...}; }` |
| **Option types** | `lib.types.*` with `description`; `literalExpression` for examples; submodules for nested records |
| **Conditionals** | `mkIf`, `mkMerge`, `optionalAttrs`, `filterAttrs` — no `with` |
| **Naming** | kebab-case options and attrs; concise locals (`cfg`) |
| **Paths** | `xdg.configFile` for XDG paths; `home.file` for dotfiles; `pkgs.formats.json {}` / `pkgs.formats.yaml {}` for generated config |
| **Auto-import** | `customLib.scanPaths` from `infra-nixCfg` for `flake/`, `modules/home/`, `flake/actions/` |
| **Formatting** | `nix fmt` runs `alejandra` + `deadnix` + `statix` |
| **EditorConfig** | UTF-8, LF, 2-space indent, trim trailing whitespace |

### Anti-Patterns

- **Do not hand-edit** `.github/workflows/*.yml` — regenerate via `nix run .#render-workflows`
- **Do not commit secrets** — use agenix/ragenix; `.env` must stay in `.gitignore`
- **Do not force-push to `main`** — Conventional Commits required
- **Do not duplicate** command text in tool-specific dirs — modify common markdown instead
- **Do not bypass** `cfg.enable` guards
- **Avoid deep nesting** — prefer early returns and explicit error handling
- **No broad reads** of reference files in tool generators — load only what's needed

### Commits

Conventional Commits format: `type(scope): description`. Examples:

```text
feat(pi): add fetch extension with npm deps
fix(voice): guard missing brewCasks.wispr-flow
chore(pkgs): bump lightpanda source via nvfetcher
docs(readme): convert to tables + mermaid
refactor(coding): move assistants out of coding/
```

Run `nix fmt` and `nix flake check` before committing.

______________________________________________________________________

## Commands

### Common

```bash
nix fmt                                        # Format all Nix files (alejandra + deadnix + statix)
nix -vL flake check --impure --all-systems --no-build  # Validate flake
nix build .#<attr>                             # Build a package (e.g. .#wacli, .#zai)
nix develop                                    # Enter dev shell
```

### Project-specific

```bash
nix run .#render-workflows                     # Regenerate .github/workflows/*.yml
nix run .#pre-commit                           # Run pre-commit hooks
pkgs-update                                    # (in devshell) Refresh pkgs/_sources/
nix run github:DivitMittal/ai-nixCfg#ai --impure  # Drop into ephemeral AI shell
nix shell github:DivitMittal/ai-nixCfg --impure   # Augment current shell's PATH
```

### Build outputs

```bash
nix build .#wacli                              # WhatsApp CLI
nix build .#lightpanda                         # Headless browser
nix build .#zai                                # Z.AI CLI
nix build .#Perplexity-bin                     # Perplexity desktop (darwin only)
```

______________________________________________________________________

## Related Repositories

- [DivitMittal/infra-nixCfg](https://github.com/DivitMittal/infra-nixCfg) — Main Nix configurations repository (provides `customLib.scanPaths` and `customLib.mkUvxBin`)

______________________________________________________________________

## For AI Agents

Context files (`AGENTS.md`, `.claude/rules/*.md`) are checked in but `.claude/agents/`, `.codex/`, `.opencode/` per-project state is generated — run `apm compile` before exploring the repo to get directory-level guidance.

The shared content library at `config/home/harnesses/_common/` is the canonical source for commands/skills/agents/rules — do **not** duplicate content in tool-specific directories; modify the common markdown and let the tool generators re-render.
