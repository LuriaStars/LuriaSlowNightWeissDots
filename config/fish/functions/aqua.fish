function aqua --description 'Run a command detached from the terminal'
    nohup $argv >/dev/null 2>/dev/null &
    disown
end
