# ^O: every action for the pick in one searchable list.
Output demo/actions.gif
Require nvim
Source demo/setup.tape
# After the Source, never before it: VHS only applies the Set commands that
# come ahead of the first Env, and the settings live in setup.tape.
Env EDITOR "nvim"
Show
Sleep 600ms

Type "rp"
Sleep 300ms
Enter
Sleep 1200ms
Type@160ms "zen"
Sleep 900ms
Ctrl+O
Sleep 2000ms
Type@200ms "ed"
Sleep 1200ms
Enter
Sleep 3000ms
