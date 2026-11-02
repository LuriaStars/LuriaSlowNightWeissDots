import os
from datetime import datetime
from pathlib import Path
from kitty.boss import get_boss
from kitty.fast_data_types import Screen, Color
from kitty.tab_bar import DrawData, ExtraData, TabBarData, as_rgb, draw_title

# Warm palette — Mona Lisa theme
ACTIVE_FG   = 0x110b0d  # near-black for max contrast on golden pill
INACTIVE_BG = 0x2d1f15  # warm dark-brown pill
INACTIVE_FG = 0xc8a87a  # warm muted gold text

# Rounded powerline caps (Nerd Fonts U+E0B6 / U+E0B4)
L = ''   # left  half-circle
R = ''   # right half-circle

# exe name → Nerd Font icon (safe BMP range)
ICONS: dict[str, str] = {
    'fish':     '', 'bash':    '', 'zsh':  '', 'sh': '',
    'nvim':     '', 'vim':     '',
    'python':   '', 'python3': '',
    'node':     '', 'git':     '', 'lazygit': '',
    'cargo':    '', 'make':    '',
    'code':     '', 'ssh':     '',
    'htop':     '', 'btop':    '',
    'yay':      '', 'pacman':  '',
}
DEFAULT_ICON = ''  # generic terminal

_cached_bg: tuple[Color, int] | None = None
_log_path:  Path | None = None


def _log(msg: str) -> None:
    global _log_path
    try:
        if _log_path is None:
            xdg = Path(os.getenv('XDG_STATE_HOME', str(Path.home() / '.local' / 'state')))
            _log_path = xdg / 'kitty' / 'tab_bar.log'
            _log_path.parent.mkdir(parents=True, exist_ok=True)
        with open(_log_path, 'a') as f:
            f.write(msg + '\n')
    except Exception:
        pass


def _rgb_color(h: int) -> Color:
    return Color((h >> 16) & 0xFF, (h >> 8) & 0xFF, h & 0xFF)


def _terminal_bg() -> tuple[Color, int]:
    global _cached_bg
    try:
        out = get_boss().call_remote_control(None, ('get-colors', '--match=recent:0'))
        for line in out.split('\n'):
            if line.startswith('background'):
                h = int(line.split()[1].lstrip('#'), 16)
                _cached_bg = _rgb_color(h), as_rgb(h)
                return _cached_bg
    except Exception:
        pass
    return _cached_bg or (_rgb_color(0x110b0d), as_rgb(0x110b0d))


def _exe_icon(tab: TabBarData) -> str:
    try:
        tm = get_boss().active_tab_manager
        if tm:
            for t in tm.tabs:
                if t.id == tab.tab_id:
                    w = t.active_window
                    if w:
                        child = getattr(w, 'child', None)
                        argv  = getattr(child, 'argv', None) if child else None
                        if argv:
                            return ICONS.get(Path(argv[0]).name, DEFAULT_ICON)
    except Exception:
        pass
    return DEFAULT_ICON


def _active_cwd() -> str:
    try:
        tm = get_boss().active_tab_manager
        if tm and tm.active_window:
            raw  = tm.active_window.cwd_of_child or ''
            home = os.getenv('HOME', '')
            return ('~' + raw[len(home):]) if raw.startswith(home) else raw
    except Exception:
        pass
    return ''


def _fit(s: str, n: int) -> str:
    return s if len(s) <= n else s[:max(n - 1, 0)] + '…'


# ── public entry point ────────────────────────────────────────────────────────

def draw_tab(
    draw_data: DrawData, screen: Screen, tab: TabBarData,
    before: int, max_title_length: int, index: int,
    is_last: bool, extra_data: ExtraData,
) -> int:
    try:
        bg_color, bg_int = _terminal_bg()
        _draw_pill(draw_data, screen, tab, max_title_length, index, is_last, bg_color, bg_int)
    except Exception as e:
        _log(f'draw_tab error: {e}')
    return screen.cursor.x


def _draw_pill(
    draw_data: DrawData, screen: Screen, tab: TabBarData,
    max_title_length: int, index: int, is_last: bool,
    bg_color: Color, bg_int: int,
) -> None:
    if tab.is_active:
        pill_bg = as_rgb(draw_data.active_bg.rgb)
        pill_fg = as_rgb(ACTIVE_FG)
    else:
        pill_bg = as_rgb(INACTIVE_BG)
        pill_fg = as_rgb(INACTIVE_FG)

    icon = '★' if tab.is_active else '☆'  # ★ active (U+2605), ☆ inactive (U+2606)

    # space before pill
    screen.cursor.bg = bg_int
    screen.cursor.fg = bg_int
    screen.draw(' ')

    # left rounded cap
    screen.cursor.bg = bg_int
    screen.cursor.fg = pill_bg
    screen.draw(L)

    # pill interior: icon + template-rendered title
    screen.cursor.bg = pill_bg
    screen.cursor.fg = pill_fg
    screen.cursor.bold   = tab.is_active
    screen.cursor.italic = False
    screen.draw(f' {icon} ')
    draw_title(draw_data, screen, tab, index, max(max_title_length - 6, 4))
    screen.draw(' ')
    screen.cursor.bold = False

    # right rounded cap
    screen.cursor.bg = bg_int
    screen.cursor.fg = pill_bg
    screen.draw(R)

    # flush-right status (cwd + clock) after the last tab
    if is_last:
        cwd   = _active_cwd()
        clock = datetime.now().strftime('%H:%M')
        parts = []
        if cwd:
            parts.append(f' {cwd}')   # folder icon + path
        parts.append(f' {clock}')      # clock icon + time
        right_text = '   '.join(parts) + ' '

        remaining = screen.columns - screen.cursor.x
        if remaining > len(right_text):
            display = _fit(right_text, remaining)
            screen.cursor.bg    = bg_int
            screen.cursor.fg    = as_rgb(INACTIVE_FG)
            screen.cursor.bold  = screen.cursor.italic = False
            screen.draw(' ' * (remaining - len(display)))
            screen.draw(display)
