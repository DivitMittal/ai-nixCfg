{
  lib,
  pkgs,
}: let
  harnesses = ../config/home/harnesses;
  claude = (import (harnesses + "/claude/common.nix") {inherit lib;}).programs.claude-code;
  codex = (import (harnesses + "/codex/common.nix") {inherit lib;}).programs.codex;
  inherit (import (harnesses + "/_common/commands") {inherit lib;}) commandMeta;
  # Project slash commands require a string for argument-hint, including bracketed hints.
  claudeCommands = lib.mapAttrs (name: content: let
    hint = commandMeta.${name}.argument-hint or null;
  in
    if hint == null
    then content
    else lib.replaceStrings ["argument-hint: ${hint}\n"] ["argument-hint: ${builtins.toJSON hint}\n"] content)
  claude.commands;
  deny = (import (harnesses + "/claude/permissions.nix") {}).programs.claude-code.settings.permissions.deny;
  deepwiki = import (harnesses + "/_common/deepwiki.nix");
  json = pkgs.formats.json {};
  file = name: text: {
    inherit name;
    path = pkgs.writeText (builtins.baseNameOf name) text;
  };
  textFiles = prefix: suffix: lib.mapAttrsToList (name: file "${prefix}${name}${suffix}");
  shellInstructions = ''
    In a prepared cloud worker, load the toolchain in Bash with
    `source "$HOME/.local/state/ai-nixcfg-cloud/env"`.
  '';
  # Allowlist cloud-portable skills; local-only skills (e.g. aven, herdr, pocock)
  # depend on host tools or home-manager paths unavailable in cloud workers.
  portableSkillNames = [
    "conventional-commits"
    "home-manager-modules"
    "nix-flakes"
  ];
  portableCodexSkills = lib.getAttrs portableSkillNames codex.skills;
  portableClaudeSkills = lib.getAttrs portableSkillNames claude.skills;
  settings = json.generate "claude-settings.json" {
    permissions = {inherit deny;};
    hooks.SessionStart = [
      {
        hooks = [
          {
            type = "command";
            command = ''bash "''${CLAUDE_PROJECT_DIR:-.}/.claude/ai-nixcfg-session.sh"'';
            timeout = 10;
          }
        ];
      }
    ];
  };
in
  pkgs.linkFarm "cloud-agent-config" (
    [
      (file "codex/AGENTS.md" (codex.context + "\n\n" + shellInstructions))
      (file "claude/.claude/rules/ai-nixcfg.md" (codex.context + "\n\n" + shellInstructions))
      {
        name = "claude/.claude/settings.json";
        path = settings;
      }
      {
        name = "claude/.claude/ai-nixcfg-session.sh";
        path = ./claude-session.sh;
      }
      (file "cursor/.cursor/rules/ai-nixcfg.mdc" ''
        ---
        alwaysApply: true
        ---
        ${codex.context}

        ${shellInstructions}
      '')
      {
        name = "optional/claude/.mcp.json";
        path = json.generate "claude-mcp.json" {mcpServers = {inherit deepwiki;};};
      }
      {
        name = "optional/cursor/deepwiki.json";
        path = json.generate "cursor-deepwiki.json" {inherit (deepwiki) url;};
      }
    ]
    ++ textFiles "codex/.agents/skills/" "/SKILL.md" portableCodexSkills
    ++ textFiles "cursor/.cursor/skills/" "/SKILL.md" portableCodexSkills
    ++ textFiles "claude/.claude/skills/" "/SKILL.md" portableClaudeSkills
    ++ textFiles "claude/.claude/agents/" ".md" claude.agents
    ++ textFiles "claude/.claude/commands/" ".md" claudeCommands
  )
