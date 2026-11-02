function rice-environment --description "ls -a overview of the customizable quickshell/caelestia rice"
    set -l qs ~/.config/quickshell/caelestia
    set -l cael ~/.config/caelestia

    if command -q eza
        echo (set_color cyan)"-- plugin/src/Caelestia/Config  (native config classes, backs shell.json)"(set_color normal)
        eza -a --group-directories-first --icons=never $qs/plugin/src/Caelestia/Config

        echo
        echo (set_color cyan)"-- quickshell/caelestia/modules  (on-screen components, 2 levels)"(set_color normal)
        eza -a --tree --level=2 --group-directories-first --icons=never $qs/modules

        echo
        echo (set_color cyan)"-- quickshell/caelestia/components  (shared widgets)"(set_color normal)
        eza -a --group-directories-first --icons=never $qs/components
    else
        echo (set_color cyan)"-- plugin/src/Caelestia/Config  (native config classes, backs shell.json)"(set_color normal)
        ls -a $qs/plugin/src/Caelestia/Config

        echo
        echo (set_color cyan)"-- quickshell/caelestia/modules  (on-screen components, 2 levels)"(set_color normal)
        tree -a -L 2 $qs/modules

        echo
        echo (set_color cyan)"-- quickshell/caelestia/components  (shared widgets)"(set_color normal)
        ls -a $qs/components
    end

    echo
    echo (set_color cyan)"-- caelestia  (shell/hypr settings)"(set_color normal)
    ls -a $cael
end
