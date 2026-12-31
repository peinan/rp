#!/usr/bin/env zsh
#
# Render the README demos with VHS, inside a throwaway $HOME.
#
#   zsh demo/render.zsh             # every clip
#   zsh demo/render.zsh hub         # only the ones named
#
# See demo/README.md for what to check before committing the result.

set -eu
cd "${0:A:h:h}"

# The terminal is set in Kusunoki Mono (github.com/peinan/kusunoki-mono), and
# this is where its Homebrew cask puts it. VHS hands the font's name to a
# browser, which draws in another font without a word when it has none of that
# name, so the check is here.
if [[ ! -e ~/Library/Fonts/KusunokiMono-Regular.otf ]]; then
    print -u2 "render.zsh: the Kusunoki Mono font is not installed"
    exit 1
fi

# The repositories the picker lists, all under github.com/$owner. Only public,
# non-fork ones belong here: the recording is published, and it shows these
# names and their top-level files.
owner=peinan
repos=(dotfiles homebrew-tap kusunoki-mono nordic-transparent.nvim nvim tmux zenn)

# /private/tmp rather than /tmp or $TMPDIR: `ghq root` resolves symlinks, and
# the prompt only shortens a path to ~ when it starts with $HOME as written.
home=$(mktemp -d /private/tmp/rp-demo.XXXXXX)
# tmux keeps its socket under $TMUX_TMPDIR. The recording gets that pointed
# here, so whichever tmux command starts a server, the tape's or one rp runs,
# it is a server of its own and no real one is in reach. Killing it names the
# socket, because a bare `tmux kill-server` would follow the caller's $TMUX.
socket="$home/tmux-$UID/default"
kill_tmux() {
    if [[ -S "$socket" ]]; then
        tmux -S "$socket" kill-server 2>/dev/null || true
    fi
}
cleanup() {
    kill_tmux
    rm -rf -- "$home"
}
trap cleanup EXIT

# The list above is a claim; this is what enforces it. git runs with no user or
# system configuration and no prompt, so it has no credential to offer: a
# repository that is not public fails to clone, and `set -e` stops the render
# before anything is recorded.
seed="$home/.seed"
for repo in $repos; do
    env -i PATH="$PATH" HOME="$home" \
        GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 \
        git clone --quiet --depth 1 \
        "https://github.com/$owner/$repo" "$seed/github.com/$owner/$repo"
done

# VHS starts zsh without startup files, so each tape sources this itself. The
# shells tmux starts read it on their own, after macOS's /etc/zshrc has given
# them a history file. They would write it as they die, which is after cleanup
# has begun deleting $home, and the directory would outlive the render.
cat > "$home/.zshrc" <<EOF
source "$PWD/rp.plugin.zsh"
PROMPT='%F{blue}%~%f %F{green}❯%f '
unset HISTFILE
EOF

# Without this `rp create` prints git's paragraph about choosing a branch name.
cat > "$home/.gitconfig" <<'EOF'
[init]
	defaultBranch = main
EOF

# The status line is the session list, so that a new session shows up as a new
# entry. status-right is emptied because its default prints the hostname.
cat > "$home/.tmux.conf" <<'EOF'
set -g status-style "bg=black,fg=white"
set -g status-left-length 80
set -g status-left "#{S/i: #S ,#[bg=blue#,fg=black#,bold] #S #[default]}"
set -g status-right ""
set -g window-status-format ""
set -g window-status-current-format ""
EOF

(( $# )) || set -- hub actions session
for clip in "$@"; do
    # Every clip starts from the same repositories, whatever ran before it.
    rm -rf -- "$home/ghq"
    cp -R "$seed" "$home/ghq"

    # env -i keeps the caller's shell out of the recording: no gh login, no
    # RP_* or fzf settings, no $TMUX or $HERDR_ENV to pick the wrong
    # multiplexer. The two GIT_ variables keep `rp get` anonymous as well.
    env -i PATH="$PATH" HOME="$home" SHELL="${commands[zsh]}" LANG=en_US.UTF-8 \
        GHQ_ROOT="$home/ghq" GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 \
        TMUX_TMPDIR="$home" \
        vhs "demo/$clip.tape"

    kill_tmux
done
