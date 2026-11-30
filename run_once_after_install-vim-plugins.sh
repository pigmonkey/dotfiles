#!/bin/sh

# Silent Ex mode never waits for input, so this works without a terminal
# and on a first run, before .vimrc's colorscheme is installed.  -s skips
# .vimrc unless named with -u.
if hash vim 2> /dev/null; then
    vim -E -s -u "$HOME/.vimrc" +PlugInstall! +qall
fi
