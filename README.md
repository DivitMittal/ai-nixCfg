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

## Contents

- [Planes](#planes)
- [Rendering](#rendering)
- [Inference routing](#inference-routing)
- [Trust](#trust)
- [Packaging](#packaging)
- [Assurance](#assurance)
- [Constraints](#constraints)
- [License](#license)

______________________________________________________________________

## Planes

A [Home Manager](https://github.com/nix-community/home-manager) layer for agentic tooling on Linux and macOS, consumed by
[infra-nixCfg](https://github.com/DivitMittal/infra-nixCfg). Reusable modules
are exported separately from the personal configuration composed on top of them.

| Plane | Coverage |
| --- | --- |
| Interactive harnesses | [Claude Code](https://github.com/anthropics/claude-code), [Codex](https://github.com/openai/codex), [Copilot CLI](https://github.com/github/copilot-cli), [OpenCode](https://github.com/anomalyco/opencode), [Crush](https://github.com/charmbracelet/crush), [Antigravity CLI](https://antigravity.google/), [IBM Bob](https://bob.ibm.com/), [Pi](https://github.com/earendil-works/pi), [Kimi Code](https://github.com/MoonshotAI/kimi-cli), [Jcode](https://github.com/1jehuang/jcode) |
| Persistent agents | [Hermes Agent](https://github.com/NousResearch/hermes-agent), [OpenClaw](https://github.com/openclaw/openclaw) |
| Tool protocol | [MCP](https://modelcontextprotocol.io/) registry with per-harness projection: repository documentation, code research, neural search, mobile UI automation |
| Shared semantics | Commands, skills, subagents and rules from one content library |
| Inference gateway | [CLIProxyAPI](https://github.com/kaitranntt/CLIProxyAPIPlus) client with OpenAI- and Anthropic-compatible surfaces |
| Context economy | [Headroom](https://pypi.org/project/headroom-ai/) proxy, [`rtk`](https://github.com/rtk-ai/rtk) output compression, terse-output skills |
| Orchestration | [Gas City](https://github.com/gastownhall/gascity) with a [Rex runtime provider](https://github.com/docbobo/rex-gascity), [Zeroshot](https://github.com/the-open-engine/zeroshot), [OpenSpec](https://github.com/Fission-AI/OpenSpec), [n8n](https://n8n.io/) |
| Work state | [Aven](https://github.com/raine/aven), [Beads](https://github.com/gastownhall/beads) and their terminal front ends |
| Retrieval and browsing | [Code-graph](https://github.com/colbymchenry/codegraph) and semantic search, [Lightpanda](https://github.com/lightpanda-io/browser), [`agent-browser`](https://github.com/vercel-labs/agent-browser) |
| Modalities | [Talon](https://talonvoice.com/) and dictation, speech, image, video and music generation CLIs |
| Messaging | Chat-network launchers that are never registered with agents automatically |
| Confinement | Sandboxed harness through [sandnix](https://github.com/srid/sandnix) |

## Rendering

```mermaid
flowchart LR
  lib["tool-agnostic<br/>content library"] --> gen["per-harness generators"]
  meta["capability metadata"] --> gen
  mcp["MCP registry"] --> gen
  gen --> fm["frontmatter"] & pr["prompts"] & sk["skills"] & ctx["context files"]
  fm & pr & sk & ctx --> h["harness-native<br/>configuration"]
```

- **Single-source semantics.** Harnesses disagree on formats, tool names and permission grammar. Content is authored once and lowered into each dialect.
- **Mutable-config coexistence.** Where a harness rewrites its own settings, activation overlays the declared keys and preserves the rest.
- **Capability gating.** GUI, voice, [Homebrew](https://brew.sh/) and secret-dependent features degrade by option presence, so the same modules evaluate standalone.

## Inference routing

One LAN gateway holds every OAuth session and provider key. Harnesses opt in
through named providers or wrappers. Nothing is routed by default, and no global
base-URL variables are set, so each tool keeps its own login when the gateway is
down.

## Trust

- Provider and gateway credentials come from [agenix](https://github.com/ryantm/agenix) at runtime and are never rendered into the store.
- Harness hooks deny destructive shell patterns and environment-file access before execution.
- One switch opts every configured tool out of telemetry, crash reporting and session sharing.

## Packaging

36 first-party derivations cover agents, model CLIs, MCP servers and skill
bundles, tracked by [nvfetcher](https://github.com/berberman/nvfetcher) and refreshed in CI. [`llm-agents.nix`](https://github.com/numtide/llm-agents.nix) supplies most
of the rest, with pinned ephemeral launchers where it lacks a platform.

## Assurance

- Eval-time suites pin generated files, environment wiring and assertions for each exported module and the composed profile, without building anything.
- The settings overlay has its own unit tests.
- Formatting, Git hooks and CI workflows are generated from Nix.

## Constraints

- `x86_64-darwin` stays on [nixpkgs](https://github.com/NixOS/nixpkgs) 26.05, and several agents reach it only through runtime launchers.
- Some launchers resolve upstream packages at run time, outside the lockfile.
- The gateway itself is deployed by infra-nixCfg, not by this repository.

## License

Source-available under [HONCL-1.0](./LICENSE).
