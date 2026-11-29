self: {pkgs, ...}: let
  sharedLib = import (self.inputs.infra-nixCfg + "/lib/custom.nix") {inherit (self.inputs.nixpkgs) lib;};
  customLib =
    sharedLib
    // {
      ## mkBunxBin is partially applied the same way infra-nixCfg does in mkCfg.
      mkBunxBin = sharedLib.mkBunxBin pkgs;
      ## Local variant of infra-nixCfg's mkZbxBin: that one hardcodes
      ## pkgs.customDarwin.zerobrew-bin, an overlay attr this repo doesn't have.
      ## Takes the zerobrew package and target binary name explicitly instead,
      ## since a Homebrew formula's name doesn't always match its binary
      ## (e.g. formula `gastown` installs binary `gt`).
      mkZbxBin = pkgs: zerobrewPkg: formula: binName:
        pkgs.writeShellScriptBin binName ''exec ${zerobrewPkg}/bin/zbx ${formula} "$@"'';
    };
in {
  imports = [
    (self.inputs.import-tree ./home)
    self.homeManagerModules.default
    self.inputs.nix-openclaw.homeManagerModules.openclaw
    self.inputs.hermes-agent-hm.homeManagerModules.default
    self.inputs.pi-nix.homeManagerModules.default
  ];

  _module.args = {
    ai-nixCfg = self;
    inherit customLib;
  };
}
