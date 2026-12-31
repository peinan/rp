#!/usr/bin/env zsh
#
# Join the three clips into one captioned video, demo/rp-demo.mp4: the terminal
# as a window on a backdrop, above it a sentence on what is going on, and in its
# bottom right corner the keys as they are pressed.
#
#   zsh demo/video.zsh
#
# The captions are timed against the GIFs as they are; see demo/README.md.

set -eu
cd "${0:A:h:h}"

clips=(hub actions session)

# Each of the two captions has a table. A row names a clip and frames of it; the
# clips run at 25 frames a second.
# ImageMagick expands % in the text, so a literal one is written %%.

# The sentence: the frame it comes up on, and what it says. It stays until the
# next row of the same clip, and it starts a little ahead of the keys it is
# about, to be read by the time they are pressed.
says=(
    hub        0  'Bare rp lists your repositories'
    hub       64  'Type to filter, Enter to cd there'
    hub      131  'Or pass a query and skip the picker'
    actions    0  'Pick a repository first…'
    actions   81  '…then Ctrl+O lists every action for it'
    actions  131  'The menu is searchable: ed finds “open in editor”'
    session    0  '-s opens the pick as a tmux session of its own'
    session  141  'The same flag on get: clone, then open it as a session'
    session  249  'And on create: git init, then open it as a session'
)

# The keys: something typed, then the key that sends it. A row is the frames the
# first and the last character show on, the text, then the frame the key takes
# effect on and its name. The characters between are spread evenly, which is
# within a frame of where VHS put them.
#
# Each row is a row of the stack in the corner: it comes in at the bottom and
# pushes the earlier ones up, the oldest of three out. A clip starts with none.
keys=(
    hub       14   16  'rp'                               26  Enter
    hub       70   73  'nv'                              105  Enter
    hub      137  149  'rp dot'                          159  Enter
    actions   14   16  'rp'                               26  Enter
    actions   56   63  'zen'                              88  Ctrl+O
    actions  136  141  'ed'                              173  Enter
    session   14   30  'rp cd -s'                         40  Enter
    session   77   84  'dot'                             109  Enter
    session  146  176  'rp get -s peinan/rp'             184  Enter
    session  254  302  'rp create -s peinan/playground'  310  Enter
)

# The frame is 1280x720. The terminal, 1200x600, is a window in it: 40 px in from
# either side and 84 px down, which leaves the sentence a line above it. So the
# window's corners are at 40,84 and 1240,684 in the numbers below.

# The backdrop runs between these two, both from the terminal's theme
# (tokyonight).
backdrop=('#3d59a1' '#9d7cd8')

# How a row of the stack looks: the box, the edge and the text of what was
# typed, then the box and the text of the key. A row with newer ones under it
# is fainter, which is these mixed with the terminal's background.
look=('#3b4261' '#a9b1d6' '#ffffff' '#7aa2f7' '#16161e')
ground='#1a1b26'

# The sentence is in SF Pro, the system font of macOS. It is one variable font,
# and ImageMagick takes a named weight of it as an index, @file[n << 16]: the
# seventh is Bold.
sans="@/System/Library/Fonts/SFNS.ttf[$(( 7 << 16 ))]"

# The keys are in the terminal's font, Kusunoki Mono
# (github.com/peinan/kusunoki-mono), which its Homebrew cask builds into
# ~/Library/Fonts.
mono=~/Library/Fonts/KusunokiMono-Regular.otf
bold=~/Library/Fonts/KusunokiMono-Bold.otf

# How many frames one clip takes to dissolve into the next.
typeset -i dissolve=8

# Nor does a caption change at once. In frames: how long a sentence takes to
# go and the next one to come, then how long a row of the stack takes to move
# up a place and a key to land. And in px, how far a sentence travels.
typeset -i goes=4 comes=5 slides=5 lands=5 rise=14

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

# A number of frames, in seconds. ffmpeg reads them with a decimal point, and
# printf writes a comma in some locales, so this one is in C's.
seconds() {
    LC_ALL=C printf '%.2f' $(( $1 / 25. ))
}

# How far along a change is on one frame, from 0 to 1, when it began on another
# and takes so many: fast at first, then slowing into place.
typeset -F 3 along
since() {
    along=$(( ($1 - $2 + 1.) / ($3 + 1) ))
    (( along < 1 )) || along=1
    along=$(( 1 - (1 - along) ** 2 ))
}

# The backdrop, which goes over the terminal: a gradient with a hole the shape
# of the window in it, so that it rounds the terminal's corners, the window's
# shadow under the hole and a hairline round it.
draw_backdrop() {
    magick \( -size 1280x720 -define gradient:angle=110 gradient:"$backdrop[1]-$backdrop[2]" \) \
        \( -size 1280x720 xc:none -fill 'rgba(8,10,25,0.6)' \
            -draw 'roundrectangle 44,98 1236,698 16,16' -blur 0x16 \) -composite \
        -alpha set \( -size 1280x720 xc:none -fill white \
            -draw 'roundrectangle 40,84 1239,683 16,16' \) -compose DstOut -composite \
        -compose Over -fill none -stroke 'rgba(255,255,255,0.14)' \
        -draw 'roundrectangle 40.5,84.5 1238.5,682.5 16,16' PNG32:"$1"
}

# A sentence, in an image the size of the space above the window: the text and
# the image, then how many px below its place it is and how opaque, from 0 to
# 1. Its shadow sets it off from the backdrop: the same letters in black,
# blurred, a little lower and underneath.
draw_says() {
    local -i y=$(( 57.5 + $3 ))
    magick -size 1280x84 xc:none -font $sans -pointsize 40 -fill white \
        -annotate +42+$y "$1" \
        \( +clone -fill black -colorize 100 -channel A -blur 0x3 -evaluate multiply 0.5 \
            +channel \) -compose DstOver -geometry +0+2 -composite \
        -channel A -evaluate multiply $4 +channel PNG32:"$2"
}

# A hundred characters of the keys' font, in pixels: a box is sized by counting
# the characters in it.
typeset -i hundred
hundred=$(magick -font $mono -pointsize 32 label:${(l:100::M:):-} -format '%w' info:)

# The stack on one frame: its rows, each of them five words. What was typed,
# and the key, which is empty until it is pressed. Then the row's place: 0 at
# the bottom and 1 more for each row up, the rows fainter as they go and the
# fourth gone; less than 0 is below the bottom, where a row comes in from. Then
# how opaque the row is and how far its key has landed, both from 0 to 1. The
# image is 700x300 and its bottom right corner is the window's, with the stack
# 22 px in and 20 px up.
draw_keys() {
    local image=$1; shift
    local -a marks
    local -i x y typed_wide key_wide
    local typed key place shown landed
    for typed key place shown landed in "$@"; do
        typed_wide=$(( ($#typed * hundred + 50) / 100 + 36 ))
        key_wide=$(( ($#key * hundred + 50) / 100 + 36 ))
        # The key grows out of the right end of the row, and what was typed
        # makes way for it.
        x=$(( 678.5 - typed_wide - landed * (key_wide + 10) ))
        y=$(( 222.5 - 68 * place ))
        marks+=(
            '(' xc:none -fill $look[1] -stroke $look[2]
            -draw "roundrectangle $x.5,$y.5 $(( x + typed_wide - 1 )).5,$(( y + 57 )).5 12,12"
            -stroke none -font $mono -fill $look[3]
            -annotate +$(( x + 18 ))+$(( y + 40 )) "$typed"
        )
        if (( $#key )); then
            x=$(( 678 - key_wide ))
            marks+=(
                '(' xc:none -fill $look[4]
                -draw "roundrectangle $x,$y $(( x + key_wide )),$(( y + 58 )) 12,12"
                -font $bold -fill $look[5]
                -annotate +$(( x + 18 ))+$(( y + 40 )) "$key"
            )
            # Until it has landed it is that much of its size, about the middle
            # of the row's right end.
            if (( landed < 1 )); then
                marks+=(-distort SRT "678,$(( y + 29 )) $landed 0")
            fi
            marks+=(')' -composite)
        fi
        # One row up it is 40 per cent of the way to the ground, two up 70, and
        # past that on its way out.
        marks+=(
            -fill $ground
            -colorize $(( place < 0 ? 0 : place < 1 ? 40 * place : place < 2 ? 10 + 30 * place : 70 ))
            -channel A -evaluate multiply $(( place < 2 ? shown : shown * (3 - place) ))
            +channel ')'
        )
    done
    # The last part is the shadow: the same shapes in black, blurred, a little
    # lower and underneath.
    magick -size 700x300 -pointsize 32 xc:none $marks -background none -flatten \
        \( +clone -fill black -colorize 100 -channel A -blur 0x6 -evaluate multiply 0.55 \
            +channel \) -compose DstOver -geometry +0+4 -composite PNG32:"$image"
}

# Write the list ffmpeg reads a caption from: frames of the video and the image
# that comes up on each, which stays until the next.
write_list() {
    local list=$1; shift
    local -i i from until
    print -r -- 'ffconcat version 1.0' > $list
    for (( i = 1; i < $#; i += 2 )); do
        from=${@[i]}
        until=${@[i + 2]:-$total}
        if (( until <= from )); then
            print -u2 -- "video.zsh: a caption changes at frame $until before the change at $from is over"
            exit 1
        fi
        print -rl -- "file ${@[i + 1]}" "duration $(seconds $(( until - from )))" >> $list
    done
}

# Where each clip starts in the video, in frames: where the one before it ends,
# less the dissolve the two share. And where its keys start to leave, which is
# where the next clip starts; those of the last one stay to the end.
typeset -A starts ends
typeset -i start=0 length total
for clip in $clips; do
    starts[$clip]=$start
    length=$(( $(ffprobe -v error -show_entries format=duration -of csv=p=0 demo/$clip.gif) * 25 + 0.5 ))
    start+=$(( length - dissolve ))
    ends[$clip]=$start
done
total=$(( start + dissolve ))
ends[$clip]=$total

draw_backdrop $tmp/backdrop.png

# Draw the sentences, and note the frame of the video each image comes up on.
# The first sentence is there from the start. Any other takes the place of the
# one before it, which goes up and out first; then it comes up and in.
said=()
say() {
    local image=says-$#said.png
    draw_says $2 $tmp/$image $3 $4
    said+=($1 $image)
}
typeset -i at step
for clip frame sentence in $says; do
    at=$(( starts[$clip] + frame ))
    if (( $#said )); then
        for (( step = 1; step <= goes; step++ )); do
            say $(( at - goes + step - 1 )) $before \
                $(( -rise * step / (goes + 1.) )) $(( 1 - step / (goes + 1.) ))
        done
        for (( step = 0; step < comes; step++ )); do
            since $(( at + step )) $at $comes
            say $(( at + step )) $sentence $(( rise * (1 - along) )) $along
        done
        at+=$comes
    fi
    say $at $sentence 0 1
    before=$sentence
done
write_list $tmp/says.txt $said

# The stack moves with every row and key, so it is drawn frame by frame. That
# takes the rows of the table the other way round, the newest first, and in
# frames of the video: the frames the characters show on, the text, the frame
# the key lands on, the key, and the frame the row starts to leave on.
timed=()
typeset -i i shows
for clip first last typed frame key in $keys; do
    chars=()
    for (( i = 1; i <= $#typed; i++ )); do
        shows=$first
        if (( $#typed > 1 )); then
            shows+=$(( ((i - 1) * (last - first) * 2 + $#typed - 1) / (2 * ($#typed - 1)) ))
        fi
        chars+=$(( starts[$clip] + shows ))
    done
    timed=("$chars" $typed $(( starts[$clip] + frame )) $key $ends[$clip] $timed)
done

# A row comes in with its first character, from one place below the bottom, and
# moves the rows before it up one as it does. So a row's place is -1, plus how
# far in it has come and how far each row after it has.
pressed=()
typeset -i now born count
typeset -F 3 place shown landed
drawn=none
for (( now = 0; now < total; now++ )); do
    rows=()
    place=-1
    for chars typed press key leaves in $timed; do
        born=${chars%% *}
        (( now >= born && now < leaves + dissolve )) || continue
        since $now $born $slides
        place=$(( place + along ))
        (( place < 3 )) || continue
        count=0
        for shows in ${=chars}; do
            (( shows > now )) || count+=1
        done
        # It leaves as its clip dissolves into the next.
        shown=1
        if (( now > leaves )); then
            shown=$(( 1 - 1. * (now - leaves) / dissolve ))
        fi
        landed=0
        if (( now < press )); then
            key=''
        else
            since $now $press $lands
            landed=$along
        fi
        rows+=("$typed[1,count]" "$key" $place $shown $landed)
    done
    if [[ "${(pj:\t:)rows}" != "$drawn" ]]; then
        drawn="${(pj:\t:)rows}"
        image=keys-$#pressed.png
        draw_keys $tmp/$image "${rows[@]}"
        pressed+=($now $image)
    fi
done
write_list $tmp/keys.txt $pressed

# The clips are joined end to end, and the backdrop and the captions go on top.
inputs=()
graph=()
typeset -i number=0
for clip in $clips; do
    inputs+=(-i demo/$clip.gif)
    graph+="[${number}:v]fps=25[$clip]"
    if (( number == 0 )); then
        graph+="[$clip]null[joined]"
    else
        graph+="[joined][$clip]xfade=fade:$(seconds $dissolve):$(seconds $starts[$clip])[joined]"
    fi
    number+=1
done
inputs+=(-i $tmp/backdrop.png -f concat -i $tmp/says.txt -f concat -i $tmp/keys.txt)
graph+="[joined]pad=1280:720:40:84[terminal]"
graph+="[terminal][${number}:v]overlay=format=rgb[window]"
graph+="[window][$(( number + 1 )):v]overlay=format=rgb[titled]"
graph+="[titled][$(( number + 2 )):v]overlay=540:384:format=rgb[captioned]"
# The terminal's colours are RGB, and a player takes a 720p file for BT.709. So
# that is the matrix it is converted with, and the tags say so.
graph+="[captioned]scale=out_color_matrix=bt709,format=yuv420p"
graph[-1]+=",setparams=color_primaries=bt709:color_trc=bt709[video]"

# No B-frames: with them the encoder draws a hard edge in a still picture a
# shade differently from one frame to the next, which shows as a flicker.
ffmpeg -loglevel error -y $inputs -filter_complex "${(j:;:)graph}" -map '[video]' \
    -c:v libx264 -preset slow -crf 16 -bf 0 -movflags +faststart demo/rp-demo.mp4
