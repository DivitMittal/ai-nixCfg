{pkgs}: let
  sources = pkgs.callPackage ../_sources/generated.nix {};
in
  {
    agent-browser = pkgs.callPackage ./agent-browser/package.nix {inherit sources;};
    aven = pkgs.callPackage ./aven/package.nix {inherit sources;};
    composio-cli = pkgs.callPackage ./composio-cli/package.nix {inherit sources;};
    discrawl = pkgs.callPackage ./discrawl/package.nix {inherit sources;};
    duetforge = pkgs.callPackage ./duetforge/package.nix {inherit sources;};
    elevenlabs-cli = pkgs.callPackage ./elevenlabs-cli/package.nix {inherit sources;};
    elevenlabs-skills = pkgs.callPackage ./elevenlabs-skills/package.nix {inherit sources;};
    flow-music-mcp = pkgs.callPackage ./flow-music-mcp/package.nix {inherit sources;};
    gc-runtime-rex = pkgs.callPackage ./gc-runtime-rex/package.nix {inherit sources;};
    gflow-cli = pkgs.callPackage ./gflow-cli/package.nix {inherit sources;};
    gflow-skills = pkgs.callPackage ./gflow-skills/package.nix {inherit sources;};
    instagram-cli = pkgs.callPackage ./instagram-cli/package.nix {};
    mattn-bsky = pkgs.callPackage ./mattn-bsky/package.nix {};
    x-cli = pkgs.callPackage ./x-cli/package.nix {};
    higgsfield-cli = pkgs.callPackage ./higgsfield-cli/package.nix {inherit sources;};
    higgsfield-skills = pkgs.callPackage ./higgsfield-skills/package.nix {inherit sources;};
    ibm-bob = pkgs.callPackage ./ibm-bob/package.nix {};
    spotify-library-mcp = pkgs.callPackage ./spotify-library-mcp/package.nix {inherit sources;};
    spotify-mcp-server = pkgs.callPackage ./spotify-mcp-server/package.nix {inherit sources;};
    treg = pkgs.callPackage ./treg/package.nix {inherit sources;};
    treg-skills = pkgs.callPackage ./treg-skills/package.nix {inherit sources;};
    wacli = pkgs.callPackage ./wacli/package.nix {inherit sources;};
    zeroclaw-bin = pkgs.callPackage ./zeroclaw/package.nix {};
    zoetrope = pkgs.callPackage ./zoetrope/package.nix {inherit sources;};
    cliproxy-antigravity = pkgs.callPackage ./cliproxy-antigravity/package.nix {inherit sources;};
    cliproxyapi-plus = pkgs.callPackage ./cliproxyapi-plus/package.nix {inherit sources;};
    jcode = pkgs.callPackage ./jcode/package.nix {inherit sources;};
    lightpanda = pkgs.callPackage ./lightpanda/package.nix {inherit sources;};
    lumen = pkgs.callPackage ./lumen/package.nix {inherit sources;};
    pi-agent-rust = pkgs.callPackage ./pi-agent-rust/package.nix {inherit sources;};
    pi-durable = pkgs.callPackage ./pi-durable/package.nix {};
    showagent = pkgs.callPackage ./showagent/package.nix {inherit sources;};
    zai = pkgs.callPackage ./zai/package.nix {inherit sources;};
  }
  // pkgs.lib.optionalAttrs (pkgs.stdenvNoCC.hostPlatform.system == "x86_64-linux") {
    leetui = pkgs.callPackage ./leetui/package.nix {inherit sources;};
  }
  // pkgs.lib.optionalAttrs (pkgs.stdenvNoCC.hostPlatform.system == "x86_64-darwin") {
    antigravity-cli = pkgs.callPackage ./antigravity-cli/package.nix {};
  }
  // pkgs.lib.optionalAttrs pkgs.stdenvNoCC.hostPlatform.isDarwin {
    terminal-browser = pkgs.callPackage ./terminal-browser/package.nix {inherit sources;};
    zerobrew-bin = pkgs.callPackage ./zerobrew-bin/package.nix {inherit sources;};
  }
