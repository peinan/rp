# Recording the README demos

The three GIFs in the README are rendered with
[VHS](https://github.com/charmbracelet/vhs) from the tapes in this directory.

| Clip | Shows | Where it appears |
| --- | --- | --- |
| `hub.gif` | Bare `rp`, then `rp dot` | Top of the README |
| `actions.gif` | `^O`, then `ed` to reach "open in editor" | Hub mode |
| `session.gif` | `-s` on `cd`, `get` and `create` | Multiplexer integration |

## Rendering

```sh
zsh demo/render.zsh                 # all three
zsh demo/render.zsh hub actions     # only the ones named
```

Each clip it renders replaces the GIF of the same name. It needs VHS (tested
with 2.0.1), zsh, git, ghq, fzf 0.63.0 or later, eza, gh, tmux and Neovim on
`PATH`, and it needs to reach github.com: the repositories in the picker are
real clones, and the session clip clones one more while it records. The
terminal is set in [Kusunoki Mono](https://github.com/peinan/kusunoki-mono),
and the render stops if that font is not installed.

## What ends up on screen

The GIFs are published, so nothing in them comes from the machine that renders
them. `render.zsh` builds a throwaway `$HOME` and starts VHS with an empty
environment.

- **Repositories.** Only the ones named in `repos` at the top of `render.zsh`.
  Keep that list to your own public repositories, forks left out. "Public" is
  enforced: they are cloned without credentials, so a private name stops the
  render before anything is recorded. "Your own" is not; the script cannot
  tell.
- **Paths.** The prompt shows `~`. The one absolute path is the throwaway
  directory, `/private/tmp/rp-demo.*`, in the output of `rp get` and
  `rp create`.
- **Accounts and servers.** The environment is emptied, so there is no gh
  login, no git credential and no `$HERDR_ENV`. tmux looks for its server
  under `$TMUX_TMPDIR`, which points into the throwaway directory, so it
  starts one of its own.

The sandbox does not cover the clipboard, so a tape must not pick "copy path".
And with no gh login in it, `^G` has nothing to list.

## Before committing

Watch each GIF through once. Every repository in it should come from `repos`
(plus `peinan/rp` and `peinan/playground`, which the session clip clones and
creates), and no path should start with `/Users`.
