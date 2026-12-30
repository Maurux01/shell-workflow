# Catppuccin Mocha theme for ranger
from ranger.gui.colorscheme import ColorScheme
from ranger.gui.color import *

class CatppuccinMocha(ColorScheme):
    progress_bar_color = 4

    def use(self, context):
        fg, bg, attr = default_colors

        if context.reset:
            return default_colors

        if context.in_browser:
            if context.selected:
                attr = reverse
            else:
                attr = normal
            if context.empty or context.error:
                fg = 1
            if context.border:
                fg = 8
            if context.media:
                fg = 2
                if context.image:
                    fg = 3
            if context.container:
                fg = 5
            if context.directory:
                fg = 4
                attr |= bold
            elif context.executable and not any((context.media, context.container, context.fifo, context.socket)):
                fg = 2
                attr |= bold
            if context.socket:
                fg = 5
                attr |= bold
            if context.fifo or context.device:
                fg = 3
                if context.device:
                    attr |= bold
            if context.link:
                fg = 6 if context.good else 1
            if context.tag_marker and not context.selected:
                attr |= bold
                if fg in (7, 8):
                    fg = 1
                else:
                    fg = 1
            if not context.selected and (context.cut or context.copied):
                fg = 8
                attr |= bold
            if context.main_column:
                if context.selected:
                    attr |= bold
                if context.marked:
                    attr |= bold
                    fg = 3
            if context.badinfo:
                if attr & reverse:
                    bg = 5
                else:
                    fg = 5

        elif context.in_titlebar:
            attr |= bold
            if context.hostname:
                fg = 1 if context.bad else 4
            elif context.directory:
                fg = 4
            elif context.tab:
                if context.good:
                    bg = 4
                    fg = 0
            elif context.link:
                fg = 6

        elif context.in_statusbar:
            if context.permissions:
                if context.good:
                    fg = 2
                elif context.bad:
                    fg = 1
            if context.marked:
                attr |= bold | reverse
                fg = 3
            if context.message:
                if context.bad:
                    attr |= bold
                    fg = 1
            if context.loaded:
                bg = self.progress_bar_color
            if context.vcsinfo:
                fg = 4
                attr &= ~bold
            if context.vcscommit:
                fg = 3
                attr &= ~bold

        if context.text:
            if context.highlight:
                attr |= reverse

        if context.in_taskview:
            if context.title:
                fg = 4
            if context.selected:
                attr |= reverse
            if context.loaded:
                if context.selected:
                    fg = self.progress_bar_color
                else:
                    bg = self.progress_bar_color

        return fg, bg, attr
