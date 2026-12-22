## Under _dagu/ so import-tree does not load it as a module.
## Every 6 hours, look at the latest run of each workflow on the default
## branch of every source repo of the owners below, and send an ntfy
## notification when the set of failing ones changes (including back to
## green). Needs `gh` signed in for the service's user, and NTFY_TOPIC
## (plus NTFY_TOKEN for a reserved topic) in programs.dagu.environmentFile.
{
  lib,
  pkgs,
}: let
  owners = ["DivitMittal" "Qezta"];

  script = pkgs.writeShellApplication {
    name = "dagu-ci-watch";
    runtimeInputs = [pkgs.gh pkgs.ntfy-sh pkgs.coreutils];
    text = ''
      state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/dagu"
      state="$state_dir/ci-watch-red.txt"
      mkdir -p "$state_dir"

      if ! gh auth status >/dev/null 2>&1; then
        echo "gh is not signed in for this user" >&2
        exit 1
      fi

      for owner in ${lib.escapeShellArgs owners}; do
        gh repo list "$owner" --no-archived --source --limit 500 \
          --json nameWithOwner,defaultBranchRef \
          --jq '.[] | select(.defaultBranchRef != null) | "\(.nameWithOwner) \(.defaultBranchRef.name)"' |
          while read -r repo branch; do
            # Latest run per workflow; a repo without Actions just yields nothing.
            gh run list --repo "$repo" --branch "$branch" --limit 50 \
              --json workflowName,conclusion,createdAt \
              --jq 'group_by(.workflowName) | map(max_by(.createdAt)) | .[]
                    | select(.conclusion == "failure" or .conclusion == "timed_out" or .conclusion == "startup_failure")
                    | .workflowName' 2>/dev/null |
              while read -r workflow; do
                printf '%s: %s\n' "$repo" "$workflow"
              done || true
          done
      done | sort >"$state.new"

      now="$(cat "$state.new")"
      previous=""
      if [ -f "$state" ]; then previous="$(cat "$state")"; fi
      printf '%s\n' "''${now:-All default branches are green.}"

      if [ "$now" = "$previous" ]; then
        rm -f "$state.new"
        exit 0
      fi
      if [ -z "''${NTFY_TOPIC:-}" ]; then
        echo "NTFY_TOPIC is not set, so no notification was sent" >&2
        rm -f "$state.new"
        exit 0
      fi

      if [ -n "$now" ]; then
        ntfy publish --title "Red CI on default branches" --tags warning "$NTFY_TOPIC" "$now"
      else
        ntfy publish --title "Default branches are green again" --tags white_check_mark "$NTFY_TOPIC" \
          "No workflow is failing on a default branch."
      fi
      mv "$state.new" "$state"
    '';
  };
in {
  description = "Notify through ntfy when default-branch CI turns red or green";
  schedule = "0 */6 * * *";
  steps = [
    {
      id = "check";
      run = lib.getExe script;
    }
  ];
}
