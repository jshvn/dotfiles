# Claude Code: the app, the `c` alias that starts it, and the jshvn/ai checkout that configures
# it. An activation step, because that repo owns its own install: the checkout is put at the
# pinned ref, told its profile (that repo's `task setup`, which writes its own state file), then
# installed. Claude Code sets AI_AGENT on what it runs, which is all that makes its git and ssh
# use the Mac's agent keys (apps/git/sign.zsh, apps/ssh/config); nothing here selects them.
{ config, lib, ... }:
let
  cfg = config.dotfiles.apps.claude-code;
  user = config.system.primaryUser;
  # activation runs as root with nix-darwin's PATH; the user steps need Homebrew's tools
  path = "${config.homebrew.prefix}/bin:/usr/bin:/bin:/usr/sbin:/sbin";
  task = "${config.homebrew.prefix}/bin/task";
  # CLAUDE_CONFIG_DIR and GROK_HOME as apps/zsh/.zshenv exports them; sudo drops them, and the
  # ai repo's install needs them: claude otherwise writes to ~/.claude, and Grok to ~/.grok
  claudeDir = "${config.users.users.${user}.home}/.config/claude";
  grokDir = "${config.users.users.${user}.home}/.config/grok";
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
    dotfiles.validate.claude-code = lib.mkIf cfg.enable "apps/claude-code/validate.zsh";
    # checkout.zsh and the two tasks/ scripts it uses come into the store by path. The chain warns
    # instead of aborting the switch (offline, an unknown ref, the ai repo's install failing);
    # task validate reads the checkout and the ai repo's state back.
    system.activationScripts.postActivation.text = lib.mkIf cfg.enable ''
      sudo -u ${user} -H env PATH=${path} AI_DIR=${cfg.dir} AI_REMOTE=git@github.com:jshvn/ai.git AI_REF=${cfg.ref} AI_SYNC=true \
        MESSAGES=${../../tasks/messages.zsh} REPO_SYNC=${../../tasks/install-repo-sync.zsh} zsh ${./checkout.zsh} \
        && sudo -u ${user} -H env PATH=${path} CLAUDE_CONFIG_DIR=${claudeDir} GROK_HOME=${grokDir} ${task} -d ${cfg.dir} setup -- ${cfg.profile} \
        && sudo -u ${user} -H env PATH=${path} CLAUDE_CONFIG_DIR=${claudeDir} GROK_HOME=${grokDir} ${task} -d ${cfg.dir} install \
        || echo "claude-code: the jshvn/ai checkout, setup or install failed (above); the switch continues" >&2
    '';
  };
}
