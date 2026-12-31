{inputs, ...}: {
  flake.homeManagerModules = {
    ## Default Import for all modules
    default = {
      lib,
      pkgs,
      ...
    }: {
      _module.args.llm-agents = inputs.llm-agents;
      _module.args.talon-nix = inputs.talon-nix;
      _module.args.talon-community = inputs.talon-community;
      imports = [(inputs.import-tree ./home)];
      # Nixpkgs has no duetforge or jcode. Selective modules set these too; the
      # default import must as well, or enabling them fails to find a package.
      programs.duetforge.package = lib.mkDefault inputs.self.packages.${pkgs.stdenvNoCC.hostPlatform.system}.duetforge;
      programs.zeroclaw.package = lib.mkDefault inputs.self.packages.${pkgs.stdenvNoCC.hostPlatform.system}.zeroclaw-bin;
      programs.jcode.package = lib.mkDefault inputs.self.packages.${pkgs.stdenvNoCC.hostPlatform.system}.jcode;
    };

    ## Individual imports (for selective usage)
    codex = import ./home/codex.nix;
    crush = import ./home/crush.nix;
    duetforge = {
      lib,
      pkgs,
      ...
    }: {
      imports = [./home/duetforge.nix];
      programs.duetforge.package = lib.mkDefault inputs.self.packages.${pkgs.stdenvNoCC.hostPlatform.system}.duetforge;
    };
    jcode = {
      lib,
      pkgs,
      ...
    }: {
      imports = [./home/jcode.nix];
      programs.jcode.package = lib.mkDefault inputs.self.packages.${pkgs.stdenvNoCC.hostPlatform.system}.jcode;
    };
    zeroclaw = {
      lib,
      pkgs,
      ...
    }: {
      imports = [./home/zeroclaw.nix];
      programs.zeroclaw.package = lib.mkDefault inputs.self.packages.${pkgs.stdenvNoCC.hostPlatform.system}.zeroclaw-bin;
    };
    n8n = import ./home/n8n.nix;
    talon = {
      _module.args.talon-nix = inputs.talon-nix;
      _module.args.talon-community = inputs.talon-community;
      imports = [./home/talon.nix];
    };
  };
}
