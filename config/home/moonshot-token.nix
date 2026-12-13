{
  config,
  inputs,
  lib,
  options,
  ...
}: let
  file = inputs.infra-nixCfg-secrets + "/secrets/ai/moonshot.age";
  path = config.age.secrets."ai/moonshot.age".path;
  shellInit = ''
    if [ -s "${path}" ] && [ -r "${path}" ]; then
      export MOONSHOT_API_KEY=$(< "${path}")
    fi
  '';
in {
  config = lib.optionalAttrs (options ? age.secrets && inputs ? infra-nixCfg-secrets && builtins.pathExists file) {
    age.secrets."ai/moonshot.age" = {inherit file;};
    programs = {
      bash.initExtra = lib.mkIf config.programs.bash.enable shellInit;
      zsh.initContent = lib.mkIf config.programs.zsh.enable shellInit;
      fish.shellInit = lib.mkIf config.programs.fish.enable ''
        if test -s "${path}"; and test -r "${path}"
          set -gx MOONSHOT_API_KEY (cat "${path}")
        end
      '';
    };
  };
}
