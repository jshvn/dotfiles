# Claude Code: the app, the `c` alias that starts it, and the jshvn/ai checkout that configures
# it. An activation step, because that repo owns its own install: the checkout is put at the
# pinned ref, told its profile (that repo's `task setup`, which writes its own state file), then
# installed.
#
# On a Mac with an agent signing key (a machines/<name>.pub), agent-signing.json is linked into
# the directory that repo's install merges into Claude Code's settings. Its env block points
# git at the Mac's own key (~/.ssh/id_ecdsa_sk_rk_agent-signing, a handle to a Secure Enclave
# key) and ssh at Apple's provider for it, so whatever Claude Code runs signs as
# agent@<name> without 1Password. The link exists before that install runs: home-manager's
# activation is the first thing in postActivation.
{ config, lib, ... }:
let
  cfg = config.dotfiles.apps.claude-code;
  user = config.system.primaryUser;
  # activation runs as root with nix-darwin's PATH; the user steps need Homebrew's tools
  path = "${config.homebrew.prefix}/bin:/usr/bin:/bin:/usr/sbin:/sbin";
  task = "${config.homebrew.prefix}/bin/task";
  # CLAUDE_CONFIG_DIR as apps/zsh/.zshenv exports it; sudo drops it, and the ai repo's install needs
  # it for every claude CLI call, which otherwise writes to ~/.claude
  claudeDir = "${config.users.users.${user}.home}/.config/claude";
in
{
  options.dotfiles.apps.claude-code = {
    enable = lib.mkOption { type = lib.types.bool; };
    profile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
    };
    ref = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "a branch (tracked and fast-forwarded) or a tag / commit (checked out detached)";
    };
    dir = lib.mkOption {
      type = lib.types.str;
      default = "${config.users.users.${user}.home}/Git/personal/ai";
      description = "where the jshvn/ai checkout lives";
    };
  };

  config = {
    assertions = [
      {
        assertion = cfg.enable == (cfg.profile != null && cfg.ref != null);
        message = "apps.claude-code: enable, profile and ref travel together";
      }
    ];
    dotfiles.provided.casks = lib.mkIf cfg.enable [ "claude-code" ];
    dotfiles.shell.aliases.claude-code = lib.mkIf cfg.enable "apps/claude-code/aliases.zsh";
    dotfiles.links.".local/state/ai/settings.d/50-agent-signing.json" = lib.mkIf (
      cfg.enable && builtins.pathExists (../../machines + "/${config.networking.hostName}.pub")
    ) "apps/claude-code/agent-signing.json";
    # checkout.zsh and the two tasks/ scripts it uses come into the store by path. The chain warns
    # instead of aborting the switch (offline, an unknown ref, the ai repo's install failing);
    # task validate reads the checkout and the ai repo's state back.
    system.activationScripts.postActivation.text = lib.mkIf cfg.enable ''
      sudo -u ${user} -H env PATH=${path} AI_DIR=${cfg.dir} AI_REMOTE=git@github.com:jshvn/ai.git AI_REF=${cfg.ref} AI_SYNC=true \
        MESSAGES=${../../tasks/messages.zsh} REPO_SYNC=${../../tasks/install-repo-sync.zsh} zsh ${./checkout.zsh} \
        && sudo -u ${user} -H env PATH=${path} CLAUDE_CONFIG_DIR=${claudeDir} ${task} -d ${cfg.dir} setup -- ${cfg.profile} \
        && sudo -u ${user} -H env PATH=${path} CLAUDE_CONFIG_DIR=${claudeDir} ${task} -d ${cfg.dir} install \
        || echo "claude-code: the jshvn/ai checkout, setup or install failed (above); the switch continues" >&2
    '';
  };
}
