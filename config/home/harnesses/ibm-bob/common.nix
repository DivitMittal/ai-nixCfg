{lib, ...}: let
  common = import ../_common {inherit lib;};
  inherit (common.lib) mkYamlFrontmatter memoryInstruction;
  inherit (common.skills) skillNames skillMeta readSkill;
  inherit (common.commands) commandNames commandMeta readCommand;
  inherit (common.agents) agentNames agentMeta readAgent;
  inherit (common.rules) ruleNames readRule;

  mkSkill = name: let
    meta = skillMeta.${name};
    frontmatter = {
      inherit (meta) name description;
    };
  in
    lib.nameValuePair ".bob/skills/${name}/SKILL.md" {
      text = mkYamlFrontmatter frontmatter + readSkill name;
    };

  ## Bob migrates global commands into skills with disable-model-invocation so
  ## they stay slash-invocable without auto-activating on every prompt.
  mkCommand = name: let
    meta = commandMeta.${name};
    frontmatter =
      {
        inherit name;
        inherit (meta) description;
        disable-model-invocation = "true";
      }
      // lib.optionalAttrs (meta ? argument-hint) {inherit (meta) argument-hint;};
  in
    lib.nameValuePair ".bob/skills/${name}/SKILL.md" {
      text = mkYamlFrontmatter frontmatter + readCommand name;
    };

  mkAgent = name: let
    id = "agent-${name}";
    meta = agentMeta.${name};
    frontmatter = {
      name = id;
      inherit (meta) description;
    };
  in
    lib.nameValuePair ".bob/skills/${id}/SKILL.md" {
      text = mkYamlFrontmatter frontmatter + readAgent name;
    };

  mkRule = name:
    lib.nameValuePair ".bob/rules/${name}.md" {
      text = readRule name;
    };
in {
  home.file =
    {
      ".bob/rules/00-memory.md".text = memoryInstruction;
    }
    // lib.genAttrs' ruleNames mkRule
    // lib.genAttrs' skillNames mkSkill
    // lib.genAttrs' commandNames mkCommand
    // lib.genAttrs' agentNames mkAgent;
}
