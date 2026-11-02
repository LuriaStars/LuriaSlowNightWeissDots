local vars = require("variables")

hl.config({
    input = {
        kb_layout          = "us,es",
        kb_options         = "grp:alt_shift_toggle",
        numlock_by_default = false,
        repeat_delay       = 250,
        repeat_rate        = 35,
        focus_on_close     = 1,

        touchpad           = {
            natural_scroll       = true,
            disable_while_typing = vars.touchpadDisableTyping,
            scroll_factor        = vars.touchpadScrollFactor,
        },
    },

    binds = {
        scroll_event_delay = 0,
    },

    cursor = {
        hotspot_padding = 1,
        hide_on_key_press = true, -- out of the way while typing; any movement brings it back
        inactive_timeout = 5,
    },
})
