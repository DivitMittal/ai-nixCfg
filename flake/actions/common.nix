{inputs, ...}: {
  imports = [
    inputs.actions-nix.flakeModules.default
  ];

  _module.args = rec {
    # Action pins shared from infra-nixCfg; bump them there, then update this input.
    ghaPins = import (inputs.infra-nixCfg + "/lib/gha-pins.nix");
    common-on = rec {
      push = {
        branches = ["master"];
        paths = [
          "flake.nix"
          "flake.lock"
          "flake/**"
          "pkgs/**"
          "modules/**"
          "config/**"
          "cloud/**"
        ];
      };
      pull_request = push;
      workflow_dispatch = {};
    };
    common-permissions = {
      contents = "write";
      id-token = "write";
    };
    common-actions = [
      {
        name = "Checkout repo";
        uses = ghaPins.checkout;
        "with" = {
          fetch-depth = 1;
          persist-credentials = false;
        };
      }
      {
        name = "Install Nix";
        uses = ghaPins.nixQuickInstall;
        # nix-quick-install-action v36 defaults to Nix 2.36.0 which dropped
        # x86_64-darwin archives; pin 2.35.6 so macos-15-intel can install Nix.
        "with".nix_version = "2.35.6";
      }
      {
        name = "Magic Nix Cache(Use GitHub Actions Cache)";
        uses = ghaPins.magicNixCache;
        "with".use-flakehub = false;
      }
    ];
  };

  flake.actions-nix = {
    pre-commit.enable = true;
    defaultValues = {
      jobs = {
        runs-on = "ubuntu-latest";
        timeout-minutes = 30;
      };
    };
  };
}
