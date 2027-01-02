#!/bin/zsh

# =============================================================================
# apps/zsh/motd/motd.zsh -- message-of-the-day banner in the jshvn brand
#
# Purpose:      Display a centered banner: the jshvn mark and name, the
#               machine name and fastfetch system info, the dotfiles repo (last commit, uncommitted
#               count, switch drift) and git news (open pull requests,
#               failing workflows, local repos left dirty or unpushed), in the
#               brand's greys for a dark surface, with the brand accent on a
#               line that needs attention. Anything slow or networked
#               is read from a cache that background jobs refresh, so the
#               banner never waits. Helpers live at file scope and rely on zsh
#               dynamic scoping to read width / reset / muted / body / accent / cache
#               from motd()'s locals. Terminals with an image protocol get the
#               mark as a PNG; others the brand's block-character mark.
# Depends on:   tput, curl, gh, git, fastfetch (optional), sed, tr, base64,
#               zsh/stat, zsh/datetime, $DOTFILEDIR, $DOTFILES_STATE/machine,
#               $XDG_CACHE_HOME,
#               apps/zsh/motd/motd_sysinfo.jsonc,
#               /run/current-system/darwin-version.json,
#               https://brand.ijosh.com/mark/jshvn-mark-on-dark-512.png.
# Side effects: stdout; background jobs rewrite $XDG_CACHE_HOME/dotfiles/motd/.
# =============================================================================

zmodload zsh/datetime
zmodload -F zsh/stat b:zstat

# Helpers rely on zsh dynamic scoping: motd() declares width/reset/muted as
# locals, and these helpers read them at call time.
# An optional third argument centers on that many columns instead of the text.
_motd_center() {
    local text="$1"
    local color="$2"
    local padding=$(( (width - ${3:-${#text}}) / 2 ))
    printf "%*s${color}%s${reset}\n" $padding "" "$text"
}

_motd_line() {
    printf "${1:-$muted}%*s${reset}\n" $width | tr ' ' "${2:-━}"
}

# Sets REPLY to $1, cut to $2 columns with an ellipsis when it would wrap.
_motd_fit() {
    local text="$1" max=$2
    if (( max < 1 )); then
        REPLY=""
    elif (( ${#text} <= max )); then
        REPLY="$text"
    elif (( max == 1 )); then
        REPLY="…"
    else
        REPLY="${text[1,max-1]}…"
    fi
}

# Prints one labelled row, truncated to the terminal. $3 is the value color;
# $4, when given, is a muted suffix such as the age of a stale cache.
_motd_row() {
    local label="$1" value="$2" color="${3:-$body}" ago="$4"
    local prefix="   ${label} › "
    _motd_fit "$value" $(( width - ${#prefix} - ${#ago} ))
    print -r -- "   ${muted}${label}${reset} › ${color}${REPLY}${muted}${ago}${reset}"
}

# Draws the PNG at $1 inline: the kitty graphics protocol (kitty, Ghostty, Rex) or
# the iTerm2 protocol (iTerm2, WezTerm). Returns 1 where neither applies, when
# the PNG is not cached yet, and inside tmux, which drops both unless
# passthrough is on.
_motd_image() {
    # Sized in columns, the unit the padding is in; the height follows the
    # font. Even, like the block-character mark and the name below it.
    local png="$1" cols=24
    [[ -r "$png" && -z "$TMUX" ]] || return 1
    local pad=$(( (width - cols) / 2 ))
    local b64=$(base64 < "$png" | tr -d '\n')

    # Rex sets TERM to xterm-256color, so it is known by TERM_PROGRAM
    if [[ "$TERM" == (xterm-kitty|xterm-ghostty) || "$TERM_PROGRAM" == rex ]]; then
        # Chunks of 4096 (the protocol's limit); q=2 keeps replies out of the
        # prompt. The terminal leaves the cursor on the image's last row.
        local i=0 more
        printf '%*s' $pad ''
        while (( i < ${#b64} )); do
            more=$(( i + 4096 < ${#b64} ))
            if (( i == 0 )); then
                printf '\e_Gf=100,a=T,c=%d,q=2,m=%d;%s\e\\' $cols $more "${b64:$i:4096}"
            else
                printf '\e_Gm=%d;%s\e\\' $more "${b64:$i:4096}"
            fi
            (( i += 4096 ))
        done
        printf '\n'
    elif [[ "$TERM_PROGRAM" == (iTerm.app|WezTerm) ]]; then
        printf '%*s\e]1337;File=inline=1;width=%d;preserveAspectRatio=1:%s\a\n' $pad '' $cols "$b64"
    else
        return 1
    fi
}

# Sets REPLY to the seconds since $1 last changed; a missing file is ancient.
# -L reads a symlink's own time: /run/current-system's is when it switched,
# while its target, like everything in the store, dates from 1970.
_motd_age() {
    local -a mtime
    if zstat -L -A mtime +mtime -- "$1" 2>/dev/null; then
        REPLY=$(( EPOCHSECONDS - mtime[1] ))
    else
        REPLY=$EPOCHSECONDS
    fi
}

# Sets REPLY to $1 seconds in the largest whole unit: now, 45m, 3h, 2d.
_motd_ago() {
    if (( $1 < 60 )); then REPLY="now"
    elif (( $1 < 3600 )); then REPLY="$(( $1 / 60 ))m"
    elif (( $1 < 86400 )); then REPLY="$(( $1 / 3600 ))h"
    else REPLY="$(( $1 / 86400 ))d"
    fi
}

# Kills process $1 and everything under it, children first: killing a parent
# first would orphan its children out of reach of pgrep -P. A job's own
# process group is not an option: zsh refuses job control without a terminal.
_motd_kill_tree() {
    local child
    for child in $(pgrep -P $1); do
        _motd_kill_tree $child
    done
    kill $1 2>/dev/null
}

# Rewrites cache file $1 from the output of function $3, in the background,
# when the file is older than $2 minutes, or than path $4 when one is given
# (a switch makes a read-back of the system before it due). A mkdir lock keeps
# it to one job however many shells start at once; a lock older than 5
# minutes belongs to a job that died, and is taken over. A watchdog kills the
# job's whole tree at 60 s (a hung gh with it), and the file is replaced only
# on success, so a failure keeps the last good copy.
_motd_refresh() {
    local file="$1" lock="$1.lock" age
    _motd_age "$file"
    age=$REPLY
    if [[ -n $4 ]]; then
        _motd_age "$4"
        (( REPLY < age )) && age=$(( $2 * 60 ))
    fi
    (( age < $2 * 60 )) && return
    mkdir -p "${file:h}"
    if ! mkdir "$lock" 2>/dev/null; then
        _motd_age "$lock"
        (( REPLY > 300 )) || return
        rm -rf "$lock"
        mkdir "$lock" 2>/dev/null || return
    fi
    {
        "$3" > "$file.$$" &
        local job=$!
        { sleep 60 && _motd_kill_tree $job } &
        local dog=$!
        wait $job && mv -f "$file.$$" "$file"
        _motd_kill_tree $dog
        rm -rf "$file.$$" "$lock"
    } </dev/null &>/dev/null &!
}

# Prints cached line $2 under label $1. A line older than three times its
# refresh age ($3 minutes) carries its age, so stale news never reads as
# current. none and clean stay in the body grey; anything else takes the
# accent. No cache yet, no line.
_motd_cached() {
    local file="$cache/$2" ago="" text color=$body
    [[ -s "$file" ]] || return
    text=$(<$file)
    [[ $text == (none|clean) ]] || color=$accent
    _motd_age "$file"
    if (( REPLY > 3 * $3 * 60 )); then
        _motd_ago $REPLY
        ago=" · $REPLY ago"
    fi
    _motd_row "$1" "$text" "$color" "$ago"
}

_motd_mark() {
    curl -fsS --max-time 10 https://brand.ijosh.com/mark/jshvn-mark-on-dark-512.png
}

# Open pull requests across jshvn's repos, Renovate's included.
_motd_prs() {
    local out
    out=$(gh search prs --owner jshvn --state open --limit 100 \
        --json repository,number --jq '.[] | "\(.repository.name)#\(.number)"') || return
    local -a prs=( ${(f)out} )
    (( $#prs )) || { print none; return }
    print -r -- "$#prs: ${(j:, :)prs[1,3]}${prs[4]:+ +$(( $#prs - 3 ))}"
}

# Workflows whose latest finished run on the default branch failed, as
# repo/workflow; one that failed and then passed drops off. A repo with no
# runs in its last 30 says nothing. One gh call per repo, all at once: in a
# row they take half a minute. Any call failing fails the refresh.
_motd_runs() {
    local repos repo branch tmp
    repos=$(gh repo list jshvn --no-archived --source --limit 200 \
        --json name,defaultBranchRef --jq '.[] | "\(.name) \(.defaultBranchRef.name)"') || return
    tmp=$(mktemp -d) || return
    # The braces matter: zsh runs a bare `a || b &` with a in the foreground
    for repo branch in ${=repos}; do
        {
            gh run list -R "jshvn/$repo" --branch "$branch" --limit 30 \
                --json workflowName,status,conclusion,createdAt --jq '
                    [.[] | select(.status == "completed")] | group_by(.workflowName)[]
                    | max_by(.createdAt)
                    | select(.conclusion | IN("failure", "timed_out", "startup_failure"))
                    | "'"$repo"'/" + .workflowName' > "$tmp/$repo" || touch "$tmp/failed"
        } &
    done
    wait
    local -a failing=( ${(f)"$(cat "$tmp"/*(N))"} )
    [[ -e "$tmp/failed" ]] && { rm -rf "$tmp"; return 1 }
    rm -rf "$tmp"
    print -r -- "${${(j:, :)failing}:-none}"
}

# Repos under ~/Git with commits not pushed or changes not committed, dotfiles
# aside (it has its own section). Nothing is fetched, so unpushed is against
# the last fetched upstream; a branch with no upstream counts as unpushed.
# --no-optional-locks keeps this off index.lock while you commit.
_motd_repos() {
    setopt local_options null_glob
    local git dir name
    local -a st unpushed dirty
    for git in ~/Git/*/*/.git; do
        dir=${git:h}
        [[ ${dir:A} == ${DOTFILEDIR:A} ]] && continue
        name=${dir:t}
        st=( "${(@f)$(git --no-optional-locks -C "$dir" status --porcelain -b 2>/dev/null)}" )
        (( $#st > 1 )) && dirty+=( $name )
        if [[ $st[1] =~ 'ahead ([0-9]+)' ]]; then
            unpushed+=( "$name ($match[1])" )
        elif [[ $st[1] == '## '* && $st[1] != *...* && $st[1] != '## HEAD '* ]]; then
            unpushed+=( "$name (no upstream)" )
        fi
    done
    local -a parts
    (( $#unpushed )) && parts+=( "unpushed: ${(j:, :)unpushed}" )
    (( $#dirty )) && parts+=( "dirty: ${(j:, :)dirty}" )
    print -r -- "${${(j: · :)parts}:-clean}"
}

# The repo's read-backs: task validate (the live system against the
# declaration; one cross line per item that drifted, exit 1) and task audit
# (state beyond the declaration and known CVEs). Audit findings are counted
# as drift and vulns separately, so a CVE does not hide in a total. A
# read-back that could not run fails the refresh, keeping the last verdict.
_motd_health() {
    local out cross=$'\xe2\x9c\x97'    # U+2717, tasks/messages.zsh's cross, in UTF-8
    local -a parts drifted drifts vulns
    out=$(task -d "$DOTFILEDIR" validate 2>&1)
    if (( $? )); then
        drifted=( ${(M)${(f)out}:#*${cross}*} )
        (( $#drifted )) || return 1
        parts+=( "validate: $#drifted drifted" )
    fi
    out=$(task -d "$DOTFILEDIR" audit 2>&1) || return 1
    if [[ $out =~ 'audit: ([0-9]+) finding' ]]; then
        drifts=( ${(M)${(f)out}:#*drift:*} )
        vulns=( ${(M)${(f)out}:#*vuln:*} )
        if (( $#drifts + $#vulns == match[1] )); then
            (( $#drifts )) && parts+=( "$#drifts drift" )
            (( $#vulns )) && parts+=( "$#vulns vuln${${$#vulns:#1}:+s}" )
        else
            parts+=( "audit: $match[1] finding${${match[1]:#1}:+s}" )
        fi
        parts+=( "task audit" )
    elif [[ $out != *'audit: clean'* ]]; then
        return 1
    fi
    (( $#drifted )) && parts+=( "task validate" )
    print -r -- "${${(j: · :)parts}:-clean}"
}

# The switch against the checkout: commits since the activated revision that
# touch the Nix side. Files linked from the checkout are live without one.
# ponytail: counts *.nix and flake.lock only, so a file an activation script
# copies into the store (${./file}) is missed. Upgrade: compare the evaluated
# toplevel with /run/current-system in a background job.
_motd_switch() {
    local json=/run/current-system/darwin-version.json n ago
    [[ -r $json && "$(<$json)" =~ '"configurationRevision": *"([0-9a-f]+)(-dirty)?"' ]] || return
    _motd_age /run/current-system
    _motd_ago $REPLY
    # A build from a dirty tree is counted from its commit like any other:
    # uncommitted shell edits, live without a switch, are the usual dirt
    ago="${match[2]:+ · dirty tree} · $REPLY ago"
    n=$(git -C "$DOTFILEDIR" rev-list --count "$match[1]..HEAD" -- '*.nix' flake.lock 2>/dev/null) ||
        { print -r -- "unknown revision ${match[1]:0:7}$ago"; return }
    (( n == 0 )) && print -r -- "current$ago" ||
        print -r -- "$n commit${${n:#1}:+s} behind$ago · task install"
}

_motd_dotfiles() {
    [[ -d "${DOTFILEDIR}/.git" ]] || return
    local last_commit=$(git -C "$DOTFILEDIR" log -1 --format="%ar" 2>/dev/null || echo "unknown")
    local changes=$(git -C "$DOTFILEDIR" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
    local switch=$(_motd_switch)
    local change_text=clean change_color=$body switch_color=$body

    (( changes > 0 )) && { change_text=$changes; change_color=$accent }
    if [[ -n $switch && ( $switch != current* || $switch == *'dirty tree'* ) ]]; then
        switch_color=$accent
    fi

    echo "${strong}DOTFILES${reset}"
    _motd_row "Last commit" "$last_commit"
    _motd_row "Changes" "$change_text" "$change_color"
    [[ -n $switch ]] && _motd_row "Switch" "$switch" "$switch_color"
    _motd_cached "Health" health 60
    echo
}

_motd_git() {
    local lines=$(
        _motd_cached "Pull requests" prs 5
        _motd_cached "Failing" runs 15
        _motd_cached "Local" repos 1
    )
    [[ -n $lines ]] || return
    echo "${strong}GIT${reset}"
    print -r -- "$lines"
    echo
}

# Prints one fastfetch line. Disk fill at 80% or more takes the accent; the
# rest of the line is already coloured by the fastfetch config.
_motd_sysinfo() {
    local line plain
    while IFS= read -r line; do
        # Fastfetch writes both \e[0m and \e[m; [0-9;]* covers the empty reset.
        plain=$(print -r -- "$line" | sed $'s/\e\\[[0-9;]*m//g')
        if [[ $plain == *'Disk › '* && $plain =~ '\(([0-9]+)%\)' ]] && (( match[1] >= 80 )); then
            print -r -- "   ${muted}Disk${reset} › ${accent}${plain#*Disk › }${reset}"
        else
            print -r -- "$line"
        fi
    done
}

function motd() {    # motd() prints the message-of-the-day banner. ex: $ motd
    # The brand's dark-surface tokens: --text, --text-body, --text-muted, --accent.
    # ponytail: 24-bit escapes only; a terminal without truecolor (Terminal.app
    # before macOS 26) shows wrong colors. Upgrade: a tput setaf 256 fallback.
    local strong=$'\e[38;2;244;247;251m'
    local body=$'\e[38;2;198;208;218m'
    local muted=$'\e[38;2;154;167;180m'
    local accent=$'\e[38;2;233;138;163m'
    local reset=$(tput sgr0)
    local width=$(tput cols)
    local cache="${XDG_CACHE_HOME:-$HOME/.cache}/dotfiles/motd"
    (( width )) || width=80

    # Refresh ages in minutes: the mark daily, GitHub every few, local repos
    # every shell that starts a minute after the last, the read-backs hourly
    # and after every switch
    _motd_refresh "$cache/mark.png" 1440 _motd_mark
    _motd_refresh "$cache/prs" 5 _motd_prs
    _motd_refresh "$cache/runs" 15 _motd_runs
    _motd_refresh "$cache/repos" 1 _motd_repos
    _motd_refresh "$cache/health" 60 _motd_health /run/current-system

    echo
    _motd_line
    echo

    # The mark: the PNG where the terminal draws one, else the brand's solid
    # form, two block characters per grid cell so the cells come out square
    if ! _motd_image "$cache/mark.png"; then
        _motd_center "  ████" "$strong"
        _motd_center "██  ██" "$strong"
        _motd_center "██████" "$strong"
    fi
    echo
    _motd_center "JOSH VAUGHEN" "$strong"
    echo

    # The machine `task setup` selected, then system info via fastfetch
    echo "${strong}SYSTEM${reset}"
    [[ -r "$DOTFILES_STATE/machine" ]] && _motd_row "Host" "$(<"$DOTFILES_STATE/machine")"
    local ff_config="${DOTFILEDIR}/apps/zsh/motd/motd_sysinfo.jsonc"
    if [[ -f "$ff_config" ]]; then
        fastfetch --config "$ff_config" 2>/dev/null | sed "s/^/   /" | _motd_sysinfo
    else
        fastfetch 2>/dev/null | sed "s/^/   /" | _motd_sysinfo || echo "   ${muted}fastfetch not configured${reset}"
    fi
    echo

    _motd_dotfiles
    _motd_git

    _motd_line
    echo
}
