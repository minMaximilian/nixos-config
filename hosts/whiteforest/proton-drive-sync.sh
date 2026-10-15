set -euo pipefail
umask 077

fail() {
  printf '%s\n' "$*" >&2
  exit 1
}

[[ $# -eq 5 ]] || fail "Expected: initialize|sync localPath remote stateDir configFile"
mode=$1
localPath=$2
remote=$3
stateDir=$4
configFile=$5
checkFilename=.proton-drive-sync-check

case "$mode" in
  initialize|sync) ;;
  *) fail "Unknown Proton Drive sync mode: $mode" ;;
esac

# Only the mount-dependent preparation service may create these roots.
[[ -d "$localPath" ]] || fail "Missing prepared local directory: $localPath"
[[ -d "$stateDir" ]] || fail "Missing prepared state directory: $stateDir"
[[ -r "$configFile" ]] || fail "Missing readable rclone configuration: $configFile"

if [[ "$mode" == initialize ]]; then
  [[ ! -e "$stateDir/initialized" ]] || fail "Proton Drive sync is already initialized"
else
  [[ -f "$stateDir/initialized" ]] || fail "Proton Drive sync has not been initialized"
  [[ -d "$stateDir/listings" ]] || fail "Missing bisync listings directory"
  [[ -f "$localPath/$checkFilename" ]] || fail "Missing local bisync access marker"
fi

# systemd signals the whole control group. Do not forward a second SIGINT:
# rclone uses that second signal to abandon its graceful shutdown.
trap 'exit 130' INT

mkdir -p -- "$stateDir/listings" "$stateDir/backups"
# Each attempt retains its own backups, including failed initialization runs.
backupDir=$(mktemp -d "$stateDir/backups/$(date -u +%Y%m%dT%H%M%SZ).XXXXXXXXXX")
trap 'rmdir --ignore-fail-on-non-empty -- "$backupDir"' EXIT
options=(
  --config "$configFile"
  --workdir "$stateDir/listings"
  --compare "size,checksum"
  --check-access
  --check-filename "$checkFilename"
  --create-empty-src-dirs
  --conflict-resolve none
  --conflict-loser num
  --max-delete 25
  --resilient
  --recover
  --max-lock 2m
  --backup-dir1 "$backupDir"
)

if [[ "$mode" == initialize ]]; then
  if [[ ! -e "$localPath/$checkFilename" ]]; then
    printf 'Proton Drive bisync access marker\n' > "$localPath/$checkFilename"
  fi
  # Retrying a failed initialization must not replace an existing cloud marker.
  rclone copyto "$localPath/$checkFilename" "${remote%/}/$checkFilename" \
    --config "$configFile" --ignore-existing
  options+=(--resync-mode path2)
fi

rclone bisync "$localPath" "$remote" "${options[@]}"

if [[ "$mode" == initialize ]]; then
  touch -- "$stateDir/initialized"
fi
