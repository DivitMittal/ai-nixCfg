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
    apm = customLib.mkUvxBin pkgs "apm" "--from apm-cli apm";
  in {
    devshells.default = {
      devshell = rec {
        name = "ai-nixCfg";
        motd = "{202}Welcome to {91}${name} {202}devshell!{reset} \n $(menu)";
        startup = {
          git-hooks.text = ''
            ${config.pre-commit.installationScript}
          '';
          ## Keep APM-generated context (AGENTS.md, CLAUDE.md, .claude/, .codex/,
          ## .mcp.json) in sync. All of it is gitignored, so a fresh clone or a
          ## change under .apm/ needs install + compile. Only runs when stale;
          ## failures warn instead of breaking the shell.
          apm-init.text = ''
            if [ -f "$PRJ_ROOT/apm.yml" ]; then
              (
                cd "$PRJ_ROOT" || exit 0
                if [ ! -f apm.lock.yaml ] || [ apm.yml -nt apm.lock.yaml ]; then
                  ${apm}/bin/apm install >/dev/null 2>&1 \
                    || echo "apm: install failed, run 'apm install' manually" >&2
                fi
                if [ ! -f AGENTS.md ] || [ apm.yml -nt AGENTS.md ] \
                  || [ -n "$(find .apm -newer AGENTS.md -print -quit 2>/dev/null)" ]; then
                  ${apm}/bin/apm compile >/dev/null 2>&1 \
                    || echo "apm: compile failed, run 'apm compile' manually" >&2
                fi
              )
            fi
          '';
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
          command = "nvfetcher -c $PRJ_ROOT/pkgs/nvfetcher.toml -o $PRJ_ROOT/pkgs/_sources";
        }
      ];
    };
  };
}
