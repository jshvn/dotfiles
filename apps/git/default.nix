# git: a base app, always on. The shared config and global ignore, the functions directory the
# config's multi-line aliases run, the signing program (sign.zsh: Josh through 1Password, an
# agent with the Mac's own key), the profile's overlay (its email, and signing on), which the
# config includes for every repository under ~/git/, and the allowed_signers file local
# signature verification reads: the profile's key.pub as Josh, then every Mac's agent signing
# keys (machines/<name>.pub) as agent@<name>.
{ config, lib, ... }:
let
  key = ../../profiles + "/${config.dotfiles.profile}/key.pub";
  # "<type> <key> <comment>"; the comment is the profile's email, the principal git verifies
  fields = lib.splitString " " (lib.trim (builtins.readFile key));
  # machines/<name>.pub: "<type> <key> [comment]" per line, the keys agents sign with on
  # that Mac; blank lines and # lines are skipped
  machines = ../../machines;
  keyLines =
    file:
    lib.filter (line: line != "" && !lib.hasPrefix "#" line) (
      map lib.trim (lib.splitString "\n" (builtins.readFile (machines + "/${file}")))
    );
  agentKeys = lib.concatMap (
    file:
    map (line: {
      name = lib.removeSuffix ".pub" file;
      fields = lib.filter (field: field != "") (lib.splitString " " line);
    }) (keyLines file)
  ) (lib.filter (lib.hasSuffix ".pub") (builtins.attrNames (builtins.readDir machines)));
  signer =
    principal: type: body:
    "${principal} namespaces=\"git\" ${type} ${body}\n";
in
{
  dotfiles.provided.formulae = [
    "git"
    "git-delta"
  ];
  dotfiles.validate.git = "apps/git/validate.zsh";
  dotfiles.links = {
    ".config/git/config" = "apps/git/config";
    ".config/git/ignore" = "apps/git/ignore";
    ".config/git/functions" = "apps/git/functions";
    ".config/git/sign.zsh" = "apps/git/sign.zsh";
    ".config/git/profile" = "profiles/${config.dotfiles.profile}/git";
  };

  assertions =
    lib.optional (builtins.pathExists key) {
      assertion = builtins.length fields == 3;
      message = "profiles/${config.dotfiles.profile}/key.pub: expected \"<type> <key> <email>\", the email being the allowed_signers principal";
    }
    ++ map (agent: {
      assertion =
        builtins.length agent.fields >= 2
        && builtins.match "(ssh-|ecdsa-|sk-).*" (lib.head agent.fields) != null;
      message = "machines/${agent.name}.pub: expected \"<type> <key>\" on each line";
    }) agentKeys;
  # every Mac gets every agent key; a profile without a key of its own yet (work) gets those lines alone
  home-manager.users.${config.system.primaryUser}.home.file.".config/git/allowed_signers" =
    lib.mkIf (builtins.pathExists key || agentKeys != [ ])
      {
        text =
          lib.optionalString (builtins.pathExists key) (
            signer (lib.elemAt fields 2) (lib.elemAt fields 0) (lib.elemAt fields 1)
          )
          + lib.concatMapStrings (
            agent: signer "agent@${agent.name}" (lib.elemAt agent.fields 0) (lib.elemAt agent.fields 1)
          ) agentKeys;
      };
}
