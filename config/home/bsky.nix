{
  config,
  inputs,
  lib,
  options,
  pkgs,
  ...
}: let
  ## mattn/bsky reads the app password from config-<profile>.json and has no
  ## password-file flag. Handles stay here; passwords stay in
  ## infra-nixCfg-secrets. Activation decrypts them and writes the JSON
  ## outside the Nix store.
  profiles = {
    divitm = {
      handle = "divitm.bsky.social";
      secret = "comms/bsky/divitm.age";
    };
    qezta = {
      handle = "qezta.bsky.social";
      secret = "comms/bsky/qezta.age";
    };
  };
  secretsInput = inputs.infra-nixCfg-secrets or null;
  fileFor = name: secretsInput + "/secrets/${name}";
  available =
    if secretsInput == null
    then {}
    else lib.filterAttrs (_: profile: builtins.pathExists (fileFor profile.secret)) profiles;
  hasAge = options ? age.secrets && available != {};
  ageBin = lib.getExe config.age.package;
  jq = lib.getExe pkgs.jq;
  writeProfile = name: profile: ''
    secretFile=${lib.escapeShellArg (fileFor profile.secret)}
    dest="$bskyDir/config-${name}.json"
    tmp=$(mktemp)
    identities=()
    ${lib.concatMapStrings (identity: ''
        if [ -r ${lib.escapeShellArg identity} ]; then
          identities+=(-i ${lib.escapeShellArg identity})
        fi
      '')
      config.age.identityPaths}
    if [ ''${#identities[@]} -eq 0 ]; then
      echo "bsky: no readable age identity; left ${name} unchanged" >&2
    elif ${ageBin} --decrypt "''${identities[@]}" -o "$tmp" "$secretFile"; then
      umask 077
      ${jq} -n \
        --rawfile password "$tmp" \
        --arg handle ${lib.escapeShellArg profile.handle} \
        --arg host "https://bsky.social" \
        --arg bgs "https://bsky.network" \
        '{handle:$handle, password:($password | sub("\n+$"; "")), host:$host, bgs:$bgs}' \
        > "$dest"
      chmod 600 "$dest"
      if ! ${jq} -e '.password | length > 0' "$dest" >/dev/null; then
        rm -f "$dest"
        echo "bsky: empty app password for ${name}" >&2
      fi
    else
      echo "bsky: could not decrypt ${name}; left the existing profile unchanged" >&2
    fi
    rm -f "$tmp"
  '';
in {
  config = lib.optionalAttrs hasAge {
    age.secrets =
      lib.mapAttrs' (
        _: profile: {
          name = profile.secret;
          value.file = fileFor profile.secret;
        }
      )
      available;

    ## launchd installs agenix secrets after this activation, so decrypt the
    ## store copy here instead of reading ~/.config/agenix.
    home.activation.bskyProfiles = lib.hm.dag.entryAfter ["writeBoundary"] ''
      bskyDir=${lib.escapeShellArg "${config.xdg.configHome}/bsky"}
      mkdir -p "$bskyDir"
      chmod 700 "$bskyDir"
      ${lib.concatStrings (lib.mapAttrsToList writeProfile available)}
      if [ -f "$bskyDir/config-qezta.json" ]; then
        rm -f "$bskyDir/config.json"
        if [ -f "$bskyDir/qezta.bsky.social.auth" ] && [ ! -e "$bskyDir/qezta-qezta.bsky.social.auth" ]; then
          mv "$bskyDir/qezta.bsky.social.auth" "$bskyDir/qezta-qezta.bsky.social.auth"
        fi
      fi
    '';
  };
}
