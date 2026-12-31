# Recording the README demos

The three GIFs in the README are rendered with
[VHS](https://github.com/charmbracelet/vhs) from the tapes in this directory.
[The captioned video](#the-captioned-video) is built from the GIFs.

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

## The captioned video

`rp-demo.mp4` is the three clips in a row, with the terminal as a window on a
backdrop. Above the window is a sentence on what is going on, and in its bottom
right corner the keys as they are pressed, the newest at the bottom. Both move
as they change: a sentence fades up into the place of the one before it, a row
of keys comes in from below and pushes the earlier ones up, and a key grows out
of the end of its row. It is for announcements, where a post takes one video.
The README does not use it.

```sh
zsh demo/video.zsh
```

It needs ffmpeg, ImageMagick and two fonts: SF Pro for the sentence, which
comes with macOS, and the terminal's Kusunoki Mono for the keys. The script
only reads the GIFs, so the video shows nothing they do not.

The captions are two tables at the top of `video.zsh`, and their rows name
frames of a clip. A sentence has the frame it comes up on. Keys have three: the
frames the first and the last typed character show on, and the frame the key
that sends them takes effect on. How long each change takes is set further
down, also in frames (`goes`, `comes`, `slides` and `lands`); two sentences
closer together than one takes to make way for the other stop the script.

The frames in the tables are the GIFs' as they are now, and no two renders time
alike. After rendering a clip again, list the frames where its picture changes
and move its rows to match:

```sh
ffmpeg -i demo/session.gif -vf "select='gt(scene,0.0007)',showinfo" -f null - 2>&1 |
    sed -n 's/.*pts_time:\([0-9.]*\).*/\1/p' | awk '{ printf "%d ", $1 * 25 + 0.5 }'
```

Typing is a run of frames a few apart, and the key is the next frame after the
run. Then watch the video through: a row on the wrong frame shows as a key that
comes up before or after the screen answers.
