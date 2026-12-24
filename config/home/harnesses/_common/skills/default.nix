{lib}: let
  inherit ((import ../lib.nix {inherit lib;})) readSkill;

  ## Skill metadata definitions
  skillMeta = {
    pocock = {
      name = "pocock";
      description = "Load a Matt Pocock skill only on explicit request, e.g. pocock tdd or pocock grill-me.";
    };
    nix-flakes = {
      name = "nix-flakes";
      description = "Deep knowledge of Nix flakes. Use when working with flake.nix, inputs, or outputs.";
      # OpenCode specific
      compatibility = "opencode";
      metadata = {
        domain = "nix";
        expertise = "flakes";
      };
    };
    home-manager-modules = {
      name = "home-manager-modules";
      description = "Home Manager module patterns. Use when creating or modifying home-manager configs.";
      compatibility = "opencode";
      metadata = {
        domain = "nix";
        expertise = "home-manager";
      };
    };
    conventional-commits = {
      name = "conventional-commits";
      description = "Conventional Commits format. Use when creating commit messages.";
      compatibility = "opencode";
      metadata = {
        domain = "git";
        expertise = "commits";
      };
    };
    ## Body is upstream's src/skill.md at the aven release pinned in
    ## pkgs/nvfetcher.toml (what `aven skill` prints); refresh it on bumps.
    aven = {
      name = "aven";
      description = "Use aven to find tasks, update status, and leave durable handoff context.";
    };
    pkms-jobs = {
      name = "pkms-jobs";
      description = "Use for the personal job tracker, application records, or job-search actions linked to Aven.";
    };
    herdr = {
      name = "herdr";
      description = "Control Herdr, a terminal multiplexer for coding agents. Use only when the user explicitly mentions Herdr or asks to use Herdr to inspect or control panes, tabs, workspaces, terminals, commands, or communication with another agent. Do not use merely because a task could benefit from a background terminal, delegation, or parallel work. Requires HERDR_ENV=1.";
    };
  };

  skillNames = builtins.attrNames skillMeta;
in {
  inherit skillMeta skillNames readSkill;
}
