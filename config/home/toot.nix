{
  config,
  inputs,
  lib,
  options,
  pkgs,
  ...
}: let
  inherit (lib) concatMapStrings concatStrings concatStringsSep escapeShellArg mapAttrs mapAttrsToList replaceStrings;
  ## toot keeps every login in one config.json. It also needs the instance
  ## OAuth app (client id and secret) next to each access token. Usernames
  ## stay here; tokens and app credentials stay in infra-nixCfg-secrets.
  ## Activation decrypts them and writes the JSON outside the Nix store.
  ## `toot activate` and `toot login` last until the next switch, which
  ## rewrites this file.
  instances = {
    "mastodon.social" = {
      baseUrl = "https://mastodon.social";
      clientId = "comms/toot/mastodon.social-client-id.age";
      clientSecret = "comms/toot/mastodon.social-client-secret.age";
    };
  };
  profiles =
    mapAttrs (
      name: profile:
        if instances ? ${profile.instance}
        then profile
        else throw "toot profile ${name} uses undeclared instance ${profile.instance}"
    ) {
      divit = {
        username = "divit";
        instance = "mastodon.social";
        secret = "comms/toot/divit.age";
      };
      qezta = {
        username = "Qezta";
        instance = "mastodon.social";
        secret = "comms/toot/qezta.age";
      };
    };
  ## Account used when a command does not pass `--as`.
  active = "qezta";

  secretsInput = inputs.infra-nixCfg-secrets or null;
  fileFor = name: secretsInput + "/secrets/${name}";
  declared =
    mapAttrsToList (_: profile: profile.secret) profiles
    ++ lib.concatMap (instance: [instance.clientId instance.clientSecret]) (lib.attrValues instances);
  ready = secretsInput != null && lib.all (name: builtins.pathExists (fileFor name)) declared;
  hasAge = options ? age.secrets && ready;
  ageBin = lib.getExe config.age.package;
  jq = lib.getExe pkgs.jq;
  activeProfile = profiles.${active};
  activeId = "${activeProfile.username}@${activeProfile.instance}";
  instVar = name: "inst_${replaceStrings ["."] ["_"] name}";
  jqArgs =
    concatStrings (mapAttrsToList (name: profile: ''
        --rawfile ${name}_token "$work/token-${name}" \
        --arg ${name}_user ${escapeShellArg profile.username} \
        --arg ${name}_instance ${escapeShellArg profile.instance} \
      '')
      profiles)
    + concatStrings (mapAttrsToList (name: instance: ''
        --rawfile ${instVar name}_id "$work/id-${name}" \
        --rawfile ${instVar name}_secret "$work/secret-${name}" \
        --arg ${instVar name}_instance ${escapeShellArg name} \
        --arg ${instVar name}_base ${escapeShellArg instance.baseUrl} \
      '')
      instances);
  dollar = name: "${"$" + name}";
  appsJson = concatStringsSep ",\n" (mapAttrsToList (instanceName: _: let
    var = instVar instanceName;
  in ''
    (${dollar "${var}_instance"}): {
      instance: ${dollar "${var}_instance"},
      base_url: ${dollar "${var}_base"},
      client_id: (${dollar "${var}_id"} | sub("\n+$"; "")),
      client_secret: (${dollar "${var}_secret"} | sub("\n+$"; ""))
    }'')
  instances);
  usersJson = concatStringsSep ",\n" (mapAttrsToList (profileName: _: ''
    (${dollar "${profileName}_user"} + "@" + ${dollar "${profileName}_instance"}): {
      username: ${dollar "${profileName}_user"},
      instance: ${dollar "${profileName}_instance"},
      access_token: (${dollar "${profileName}_token"} | sub("\n+$"; ""))
    }'')
  profiles);
  decryptAll =
    concatStrings (mapAttrsToList (name: profile: ''
        decrypt "$work/token-${name}" ${escapeShellArg (fileFor profile.secret)} ${escapeShellArg profile.secret}
      '')
      profiles)
    + concatStrings (mapAttrsToList (name: instance: ''
        decrypt "$work/id-${name}" ${escapeShellArg (fileFor instance.clientId)} ${escapeShellArg instance.clientId}
        decrypt "$work/secret-${name}" ${escapeShellArg (fileFor instance.clientSecret)} ${escapeShellArg instance.clientSecret}
      '')
      instances);
in {
  config = lib.optionalAttrs hasAge {
    age.secrets = lib.listToAttrs (map (name: {
        inherit name;
        value.file = fileFor name;
      })
      declared);

    ## launchd installs agenix secrets after this activation, so decrypt the
    ## store copy here instead of reading ~/.config/agenix.
    home.activation.tootProfiles = lib.hm.dag.entryAfter ["writeBoundary"] ''
      tootDir=${lib.escapeShellArg "${config.xdg.configHome}/toot"}
      mkdir -p "$tootDir"
      chmod 700 "$tootDir"
      work=$(mktemp -d)
      trap 'rm -rf "$work"' EXIT
      failed=0
      identities=()
      ${concatMapStrings (identity: ''
          if [ -r ${escapeShellArg identity} ]; then
            identities+=(-i ${escapeShellArg identity})
          fi
        '')
        config.age.identityPaths}
      if [ ''${#identities[@]} -eq 0 ]; then
        echo "toot: no readable age identity; left config.json unchanged" >&2
        failed=1
      fi
      decrypt() {
        if [ "$failed" -ne 0 ]; then
          return
        fi
        if ! ${ageBin} --decrypt "''${identities[@]}" -o "$1" "$2"; then
          echo "toot: could not decrypt $3; left config.json unchanged" >&2
          failed=1
        fi
      }
      ${decryptAll}
      if [ "$failed" -eq 0 ]; then
        umask 077
        if ! ${jq} -n \
          --arg active ${escapeShellArg activeId} \
          ${jqArgs}'{
            active_user: $active,
            apps: { ${appsJson} },
            users: { ${usersJson} }
          }' > "$work/config.json"; then
          echo "toot: could not build config.json; left it unchanged" >&2
          failed=1
        elif ! ${jq} -e \
          --arg active ${escapeShellArg activeId} \
          '.active_user == $active
            and (.users | has($active))
            and all(.apps[]; (.client_id | length) > 0 and (.client_secret | length) > 0)
            and all(.users[]; (.access_token | length) > 0)' \
          "$work/config.json" >/dev/null; then
          echo "toot: empty credential; left config.json unchanged" >&2
          failed=1
        else
          chmod 600 "$work/config.json"
          mv "$work/config.json" "$tootDir/config.json"
        fi
      fi
      rm -rf "$work"
      trap - EXIT
    '';
  };
}
