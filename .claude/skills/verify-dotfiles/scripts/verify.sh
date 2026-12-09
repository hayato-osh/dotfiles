#!/usr/bin/env bash
# Build a profile's Home Manager generation and drive it in a scratch HOME.
# Nothing here switches the system or touches the real HOME.
#
#   verify.sh launch [profile]   build + create the sandbox (default profile: personal)
#   verify.sh doctor             is the sandbox built from this checkout and usable?
#   verify.sh zsh <name> <cmd>…  run commands in an interactive zsh, transcript -> evidence
#   verify.sh run <name> <cmd>…  run one command with the sandbox env (no shell rc)
#   verify.sh cleanup            remove the sandbox; evidence stays
set -euo pipefail

repo=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
root=${VERIFY_ROOT:-${TMPDIR:-/tmp}/verify-dotfiles}
run=$root/run
evidence=$root/evidence
flake="path:$repo"

die() { echo "verify: $*" >&2; exit 1; }

attr() { echo "$flake#darwinConfigurations.$1.config.home-manager.users.$2.home.activationPackage"; }

sandbox_env() {
  # zsh -d skips /etc/zsh*, so PATH is set here the way the built profile would.
  env -i HOME="$run/home" USER="$(id -un)" LOGNAME="$(id -un)" \
    TERM=xterm-256color LANG=en_US.UTF-8 TMPDIR="$run/tmp" \
    PATH="$run/gen/home-path/bin:/usr/bin:/bin:/usr/sbin:/sbin" "$@"
}

launch() {
  local profile=${1:-personal} user gen
  [[ -e $run ]] && die "sandbox exists at $run; run cleanup first"
  user=$(nix eval --raw "$flake#darwinConfigurations.$profile.config.system.primaryUser")
  mkdir -p "$run/tmp" "$evidence"
  # -o keeps a GC root, so the generation survives until cleanup.
  nix build "$(attr "$profile" "$user")" -o "$run/gen"
  gen=$(readlink "$run/gen")
  printf '%s\n%s\n' "$profile" "$user" >"$run/profile"
  # Copy the symlink tree: -H follows only the top link, inner links stay links.
  cp -RH "$gen/home-files" "$run/home"
  chmod -R u+w "$run/home"
  # The built .zshrc hard-codes HISTFILE under the profile's real home. Re-point
  # it after the rc runs, before any command is entered, so history stays here.
  rm "$run/home/.zshrc"
  # shellcheck disable=SC2016 # $HOME expands in the sandbox shell, not here
  printf 'source %q\nHISTFILE=$HOME/.zsh_history\n' "$(readlink "$gen/home-files/.zshrc")" >"$run/home/.zshrc"
  echo "ready: profile=$profile user=$user gen=$gen home=$run/home"
}

doctor() {
  local profile user want have
  [[ -L $run/gen && -d $run/home && ! -L $run/home ]] || die "no sandbox; run launch"
  { read -r profile; read -r user; } <"$run/profile"
  have=$(readlink "$run/gen")
  want=$(nix eval --raw "$(attr "$profile" "$user").outPath")
  [[ $have == "$want" ]] || die "stale: sandbox=$have checkout=$want; cleanup + launch"
  [[ -x $run/gen/home-path/bin/zsh ]] || die "no zsh in home-path"
  [[ -L $run/home/.config/sheldon/plugins.toml ]] || die "sheldon config missing in sandbox"
  echo "ok: profile=$profile user=$user gen=$have"
  [[ $user == "$(id -un)" ]] || echo "note: profile user $user != $(id -un); paths under /Users/$user do not exist here"
}

log_for() { mkdir -p "$evidence"; echo "$evidence/$(date +%Y%m%d-%H%M%S)-$1.log"; }

drive_zsh() {
  local name=$1 log
  shift
  [[ -L $run/gen ]] || die "no sandbox; run launch"
  log=$(log_for "$name")
  local rc=0
  sandbox_env VERIFY_LOG="$log" VERIFY_ZSH="$run/gen/home-path/bin/zsh" \
    expect -f "$(dirname "$0")/drive-zsh.exp" -- "$@" >/dev/null || rc=$?
  # Plain copy for reading; the raw .log keeps the escape codes the terminal saw.
  perl -pe 's/\e\[[0-9;?]*[A-Za-z]//g; s/\e\][^\a]*\a//g; s/\r//g' "$log" >"${log%.log}.txt"
  grep -E '^(# rc=|verify: )' "${log%.log}.txt" || true
  echo "evidence: $log ${log%.log}.txt"
  return "$rc"
}

run_cmd() {
  local name=$1 log
  shift
  [[ -L $run/gen ]] || die "no sandbox; run launch"
  log=$(log_for "$name")
  {
    echo "\$ $*"
    local rc=0
    sandbox_env "$@" 2>&1 || rc=$?
    echo "exit=$rc"
  } | tee "$log"
  echo "evidence: $log"
}

cleanup() {
  # Only what launch created: the GC-root link and the scratch HOME.
  [[ -e $run ]] && chmod -R u+w "$run" && rm -rf "$run"
  echo "removed $run; evidence kept in $evidence"
}

case ${1:-} in
launch) shift; launch "$@" ;;
doctor) doctor ;;
zsh) shift; [[ $# -ge 2 ]] || die "usage: zsh <name> <cmd>..."; drive_zsh "$@" ;;
run) shift; [[ $# -ge 2 ]] || die "usage: run <name> <cmd>..."; run_cmd "$@" ;;
cleanup) cleanup ;;
*) sed -n '2,10p' "$0"; exit 2 ;;
esac
