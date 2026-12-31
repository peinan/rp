#!/usr/bin/env zsh
#
# Test rp without a terminal.
#
#   zsh -f tests/run.zsh
#
# Needs ghq, git and fzf 0.63.0 or newer, as rp's hub does. Exits 1 when a
# check fails.

repo="${0:A:h:h}"

# A throwaway ghq root, and nothing of the developer's: no RP_* or FZF_*
# settings, and a default branch name so that `git init` prints no hint.
tmp="${$(mktemp -d):A}" || exit 1
trap 'rm -rf -- "$tmp"' EXIT
export GHQ_ROOT="$tmp/ghq"
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=init.defaultBranch GIT_CONFIG_VALUE_0=main
unset -m 'RP_*' 'FZF_*'
unset HERDR_ENV

dotfiles="$GHQ_ROOT/github.com/user/dotfiles"
nvim="$GHQ_ROOT/github.com/user/nvim"
git init -q "$dotfiles" || exit 1
git init -q "$nvim" || exit 1

# fzf cannot open a picker without a terminal, so a function stands in for it
# and reports what a key press would have. rp calls plain `fzf`, which is what
# lets a function take its place. --filter is not a picker and goes to the
# real fzf.
picker_out="" menu_out=""
integer picker_rc=0 menu_rc=0
fzf() {
    local arg picker=menu
    for arg in "$@"; do
        case "$arg" in
            --filter=*)
                command fzf "$@"
                return
                ;;
            --print-query)
                # Only the repository picker asks for the query line. The
                # other picker these tests reach is the action menu.
                picker=repository
                ;;
        esac
    done
    cat > /dev/null    # the list rp pipes in
    if [[ "$picker" == repository ]]; then
        print -r -- "$picker_out"
        return $picker_rc
    fi
    print -r -- "$menu_out"
    return $menu_rc
}

source "$repo/rp.plugin.zsh"

integer failed=0
check() {    # check <what> <expected> <actual>
    if [[ "$2" == "$3" ]]; then
        print -r -- "ok    $1"
        return
    fi
    print -r -- "FAIL  $1"
    print -r -- "      expected: ${(qq)2}"
    print -r -- "      actual:   ${(qq)3}"
    failed=1
}

# rp runs in this shell, never in $(...): the cd it makes has to show in $PWD.
integer rc=0
run() {
    cd "$tmp"
    "$@" > "$tmp/out"
    rc=$?
}

print -r -- "zsh $ZSH_VERSION, fzf $(command fzf --version), $(ghq --version)"

for file in functions/rp rp.plugin.zsh herdr/pane.zsh herdr/action.zsh; do
    zsh -n "$repo/$file"
    check "syntax: $file" 0 $?
done

[[ "$(rp help)" == *"Repository management with ghq and fzf"* ]]
check "rp help: header" 0 $?

run rp path dot
check "rp path dot: output" "$dotfiles" "$(<$tmp/out)"
check "rp path dot: no cd" "$tmp" "$PWD"

run rp nv
check "rp nv: cd" "$nvim" "$PWD"

run rp create user/new
check "rp create: cd" "$GHQ_ROOT/github.com/user/new" "$PWD"
[[ -e "$GHQ_ROOT/github.com/user/new/.git" ]]
check "rp create: .git" 0 $?

# What the repository picker prints: the query, then the token the key queued,
# then the selection if there was one.
picker_out=$'\nhere\ngithub.com/user/dotfiles' picker_rc=0
run rp
check "hub, enter on an empty query: exit status" 0 $rc
check "hub, enter on an empty query: cd" "$dotfiles" "$PWD"

picker_out=$'user/fresh\nnew' picker_rc=1 menu_out=here menu_rc=0
run rp
check "hub, new repository: cd" "$GHQ_ROOT/github.com/user/fresh" "$PWD"
[[ -e "$GHQ_ROOT/github.com/user/fresh/.git" ]]
check "hub, new repository: .git" 0 $?

picker_out="" picker_rc=130
run rp
check "hub, esc: exit status" 0 $rc
check "hub, esc: no cd" "$tmp" "$PWD"

picker_out="" picker_rc=2
run rp
check "hub, fzf fails: exit status" 1 $rc
check "hub, fzf fails: no cd" "$tmp" "$PWD"

# A release bumps the version in functions/rp and in the manifest, and tags it.
version="$(sed -n 's/^version = "\(.*\)"$/\1/p' "$repo/herdr-plugin.toml")"
check "herdr-plugin.toml: version" "rp $version" "$(rp --version)"
if [[ "${GITHUB_REF_TYPE:-}" == tag ]]; then
    check "tag: version" "v$version" "$GITHUB_REF_NAME"
fi

(( failed )) && exit 1
print -r -- "all checks passed"
