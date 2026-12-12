{
  config,
  inputs,
  lib,
  options,
  ...
}: {
  config = lib.optionalAttrs (options ? age.secrets && inputs ? infra-nixCfg-secrets) {
    age.secrets."ai/lightpanda.age".file = inputs.infra-nixCfg-secrets + "/secrets/ai/lightpanda.age";

    # The lightpanda-cloud MCP reads LP_TOKEN. Load it from the
    # decrypted file at shell startup so the value never enters the Nix store.
    programs = let
      lightpandaToken = config.age.secrets."ai/lightpanda.age".path;
      posixInit = ''
        [ -r "${lightpandaToken}" ] && export LP_TOKEN=$(< "${lightpandaToken}")
      '';
    in {
      fish.shellInit = lib.mkIf config.programs.fish.enable ''
        if test -r "${lightpandaToken}"
          set -gx LP_TOKEN (cat "${lightpandaToken}")
        end
      '';
      bash.initExtra = lib.mkIf config.programs.bash.enable posixInit;
      zsh.initContent = lib.mkIf config.programs.zsh.enable posixInit;
    };
  };
}
