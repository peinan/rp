# -s on cd, get and create: each one lands in a tmux session of its own.
Output demo/session.gif
Require tmux
Source demo/setup.tape
Type@1ms "tmux new -s main"
Enter
# The status line. VHS trims the end of each line, so it reads just " main",
# and the command typed above never does.
Wait+Screen@10s /(?m)^ main$/
Show
Sleep 600ms

Type "rp cd -s"
Sleep 300ms
Enter
Sleep 1500ms
Type@160ms "dot"
Sleep 900ms
Enter
# Keys go to whichever session is in front, and a busy machine switches late.
# So each command waits for the prompt of the session the one before it opened;
# a Sleep here once sent half of the next command to the session left behind.
Wait+Screen@30s /peinan\/dotfiles ❯/
Sleep 1500ms

Type@70ms "rp get -s peinan/rp"
Sleep 300ms
Enter
# This one is a real clone over the network as well.
Wait+Screen@30s /peinan\/rp ❯/
Sleep 1800ms

Type@70ms "rp create -s peinan/playground"
Sleep 300ms
Enter
Wait+Screen@30s /peinan\/playground ❯/
Sleep 3000ms
