# Shared by every clip: the terminal, then a shell in ~ with rp loaded.
# It ends hidden, so a clip says Show once its own setup is done.

# Without eza rp previews with `ls -la`, which prints the owner of every file.
Require eza
# Without gh the hub footer has no ^G entry, and the README's key table has one.
Require gh

Set Shell "zsh"
Set Theme "tokyonight"
# render.zsh checks that this font is installed.
Set FontFamily "Kusunoki Mono"
Set FontSize 25
Set Width 1200
Set Height 600
Set Padding 24
Set TypingSpeed 100ms

# VHS starts the shell in the directory it was run from, and that is a real
# path with a real user name in it.
Hide
Type@1ms "cd && source ~/.zshrc && clear"
Enter
# The new prompt, so that a slow start cannot leave this line in the recording.
Wait+Screen@10s /~ ❯/
