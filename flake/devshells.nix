{
  inputs,
  lib,
  ...
}: let
  customLib = import (inputs.infra-nixCfg + "/lib/custom.nix") {inherit (inputs.nixpkgs) lib;};
in {
  imports = [inputs.devshell.flakeModule];

  perSystem = {
    pkgs,
    config,
    ...
  }: let
    apm = customLib.mkApmBin pkgs;
  in {
    devshells.default = {
      devshell = rec {
        name = "ai-nixCfg";
        motd = "{202}Welcome to {91}${name} {202}devshell!{reset} \n $(menu)";
        startup = {
          git-hooks.text = ''
            ${config.pre-commit.installationScript}
          '';
          ## Shared hook from infra-nixCfg: apm install + compile when apm.yml,
          ## the lockfile or .apm/ change, or AGENTS.md/CLAUDE.md is missing.
          apm-init.text = customLib.mkApmInit pkgs apm;
        };
        packages =
          lib.attrsets.attrValues {
            inherit
              (pkgs)
              ### LSPs & Formatters
              ## Nix
              nixd
              alejandra
              ## Package management
              nvfetcher
              ;
          }
          ## AI context
          ++ [apm];
      };
      commands = [
        {
          name = "pkgs-update";
          help = "Update package sources via nvfetcher";
          command = ''nvfetcher build -c "$PRJ_ROOT/pkgs/nvfetcher.toml" -o "$PRJ_ROOT/pkgs/_sources" "$@"'';
        }
      ];
    };
  };
}
