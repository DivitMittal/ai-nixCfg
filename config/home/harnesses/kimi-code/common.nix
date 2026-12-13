{lib, ...}: let
  common = import ../_common {inherit lib;};
  inherit (common.skills) skillNames skillMeta readSkill;
  inherit (common.commands) commandNames commandMeta readCommand;
  inherit (common.agents) agentNames agentMeta readAgent;

  mkSkills = prefix: names: meta: read:
    lib.genAttrs' names (name: let
      id = prefix + name;
    in
      lib.nameValuePair ".kimi-code/skills/${id}/SKILL.md" {
        text = ''
          ---
          name: ${id}
          description: ${builtins.toJSON meta.${name}.description}
          ---

          ${read name}
        '';
      });
in {
  home.file =
    {
      ".kimi-code/AGENTS.md".text = common.lib.memoryInstruction + "\n\n" + common.rules.combinedRules;
    }
    // mkSkills "" skillNames skillMeta readSkill
    // mkSkills "command-" commandNames commandMeta readCommand
    // mkSkills "agent-" agentNames agentMeta readAgent;
}
