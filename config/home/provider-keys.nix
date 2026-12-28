{
  config,
  inputs,
  lib,
  options,
  ...
}: let
  providers = {
    ELEVENLABS_API_KEY = "ai/elevenlabs.age";
    GROQ_API_KEY = "ai/groq.age";
    MOONSHOT_API_KEY = "ai/moonshot.age";
    # CLIProxyAPI uses a different credential in ai/openrouter.age.
    OPENROUTER_API_KEY = "ai/openrouter-env.age";
    TREG_TOKEN = "ai/treg.age";
    ZAI_API_KEY = "ai/zai.age";
  };
  fileFor = name: inputs.infra-nixCfg-secrets + "/secrets/${name}";
  available = lib.filterAttrs (_: name: builtins.pathExists (fileFor name)) providers;
  render = f: lib.concatStrings (lib.mapAttrsToList (var: name: f var config.age.secrets.${name}.path) available);
  shellInit = render (var: path: ''
    if [ -s "${path}" ] && [ -r "${path}" ]; then
      export ${var}=$(< "${path}")
    fi
  '');
in {
  config = lib.optionalAttrs (options ? age.secrets && inputs ? infra-nixCfg-secrets) {
    age.secrets = lib.genAttrs (builtins.attrValues available) (name: {file = fileFor name;});
    programs = {
      bash.initExtra = lib.mkIf config.programs.bash.enable shellInit;
      zsh.initContent = lib.mkIf config.programs.zsh.enable shellInit;
      fish.shellInit = lib.mkIf config.programs.fish.enable (render (var: path: ''
        if test -s "${path}"; and test -r "${path}"
          set -gx ${var} (cat "${path}")
        end
      ''));
    };
  };
}
