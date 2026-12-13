#!/usr/bin/env bash
# modules/negative.test.sh -- the declaration rules, proven by breaking them
#
# Purpose:      Mutate a copy of profiles/personal/default.nix five ways (an app left
#               unaccounted, a System Settings concern left unaccounted, an app
#               in the Dock switched off, a bundled VS Code extension listed
#               again, a profile naming no profiles/ directory), profiles/personal/key.pub one way (no email
#               comment, so no allowed_signers principal), machines/lerasium.pub one way (a line
#               without its key type, so no agent signer) and apps/bat/default.nix three
#               ways (a link whose source the repo does not have, a read-back registered
#               without its file, a read-back registered as a directory), and require each
#               evaluation of the lerasium machine to fail with the expected message. Runs
#               inside the nix image (`task test`), with the repo at $SRC.
# Depends on:   nix (flakes); bash; SRC env var (default /work).
# Side effects: copies under the container's /tmp only.
set -uo pipefail
SRC="${SRC:-/work}"
MACHINE="${MACHINE:-lerasium}"
failed=0

probe() { # probe NAME OLD NEW EXPECTED-SUBSTRING [FILE]
  local name="$1" old="$2" new="$3" want="$4" file="${5:-profiles/personal/default.nix}" f c out
  rm -rf "/tmp/$name" && cp -r "$SRC" "/tmp/$name"
  f="/tmp/$name/$file"
  c=$(cat "$f")
  if [ "${c//"$old"/$new}" = "$c" ]; then
    echo "  x $name: mutation '$old' matched nothing in $file"
    failed=1
    return
  fi
  printf '%s\n' "${c//"$old"/$new}" > "$f"
  out=$(nix eval --raw "path:/tmp/$name#darwinConfigurations.$MACHINE.config.system.build.toplevel.drvPath" 2>&1)
  if [ $? -ne 0 ] && grep -qF -- "$want" <<< "$out"; then
    echo "  ok $name: fails with '$want'"
  else
    echo "  x $name: expected a failure mentioning '$want'"
    grep -E 'error|assert' <<< "$out" | head -5 | while IFS= read -r l; do echo "      $l"; done
    failed=1
  fi
}

probe unaccounted-app 'dust.enable = true;' '# dust omitted' "dotfiles.apps.dust.enable' was accessed but has no value"
probe unaccounted-concern 'dock = true;' '# dock omitted' "dotfiles.system.dock' was accessed but has no value"
probe dock-app-off 'discord.enable = true;' 'discord.enable = false;' 'no Dock entry "discord"'
probe vscode-overlap 'vsix."jshvn.title-buttons"' 'extensions = [ "biomejs.biome" ]; vsix."jshvn.title-buttons"' 'apps.vscode.extensions lists what the app already bundles: biomejs.biome'
probe unknown-profile 'profile = "personal";' 'profile = "nobody";' "dotfiles.profile' is not of type"
probe key-without-email ' josh@vaughen.net' '' 'key.pub: expected "<type> <key> <email>"' profiles/personal/key.pub
probe agent-key-malformed 'sk-ecdsa-sha2-nistp256@openssh.com ' '' 'machines/lerasium.pub: expected "<type> <key>" on each line' machines/lerasium.pub
probe link-source-missing '"apps/bat/config"' '"apps/bat/confg"' 'links apps/bat/confg, which the repo does not have' apps/bat/default.nix
probe fragment-missing 'dotfiles.provided.formulae = [ "bat" ];' 'dotfiles.provided.formulae = [ "bat" ]; dotfiles.validate.bat = "apps/bat/validate.zsh";' 'dotfiles.validate: bat registers apps/bat/validate.zsh, which is not a file in the repo' apps/bat/default.nix
probe fragment-directory 'dotfiles.provided.formulae = [ "bat" ];' 'dotfiles.provided.formulae = [ "bat" ]; dotfiles.validate.bat = "apps/bat";' 'dotfiles.validate: bat registers apps/bat, which is not a file in the repo' apps/bat/default.nix

exit $failed
