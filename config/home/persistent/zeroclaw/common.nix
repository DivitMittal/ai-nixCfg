{
  config,
  lib,
  ...
}: let
  common = import ../../harnesses/_common {inherit lib;};
  inherit (common.lib) memoryInstruction;
  inherit (common.rules) combinedRules;

  sharedInstructions = memoryInstruction + "\n\n" + combinedRules;
in {
  programs.zeroclaw = lib.mkIf config.programs.zeroclaw.enable {
    settings = {
      agents.assistant.risk_profile = "local";
      risk_profiles.local.level = "supervised";
    };

    documents = {
      "SOUL.md" = ''
        # ZeroClaw

        You are ZeroClaw, a local coding and research assistant configured declaratively through Home Manager.

        Prefer concise, practical answers. Use available tools deliberately. Avoid exposing secrets or embedding private identity assumptions in generated output.
      '';

      "USER.md" = sharedInstructions;
    };
  };
}
