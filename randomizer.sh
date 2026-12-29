#!/usr/bin/env bash
# ff-random — fastfetch randomizer (png / gif / video / ascii / colorscripts)
# Cada invocación elige un archivo aleatorio de utils/ y lo muestra con fastfetch.
# kitty con gráficos -> protocolo kitty; terminal normal + chafa -> arte a color;
# sin gráficos -> ASCII (logo-type file, nunca basura binaria).
# Uso: randomizer.sh [args extra de fastfetch]
#      randomizer.sh --pool-stats          # muestra conteos por categoría y sale
#      randomizer.sh --debug               # una tirada de prueba sin ejecutar fastfetch
#      FF_CATEGORY=IMGS|GIFS|VIDS|TXTS|CS fastfetch   # fuerza una categoría (para verificar)
#      FF_FORCE_KITTY=1 / FF_FORCE_CHAFA=1 / FF_FORCE_ASCII=1  # forzar capacidad
# Si se pasa --logo / --logo-type explícito, se respeta y no se aleatoriza.

set -u

# ──0. Medida única del workflow ──────────────────────────────
# TODO logo pasa por aquí: nada supera LOGO_W x LOGO_H.
# - ASCII: se renderizan en un lienzo S (recorte por caracteres + padding) para
#   que nunca desborden ni rompan el layout. (solo render; no toca el asset)
# - colorscripts (pokémon): TODOS en tamaño S (incluidos los "large").
# - png/gif/jpg vía chafa CLI -> --size LOGO_WxLOGO_H.
# - png/gif en kitty -> fastfetch los escala a logo.width/height del config.
# Debe coincidir con logo.width/height de fastfetch/config.jsonc.
# Tamaño S (render): pequeño para que no domine la terminal.
# (solo escala/recorte de render; no modifica los assets)
LOGO_W=30
LOGO_H=14

# ──1. Localizar base de utils ─────────────────────────────────
# Orden: $FF_UTILS_DIR > ~/shell-workflow/utils > ~/.config/fastfetch/utils
#        > dir del script/utils > ~/.config/fastfetch/logos
_SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" >/dev/null 2>&1 && pwd)"
CANDIDATES=(
    "${FF_UTILS_DIR:-}"
    "$HOME/shell-workflow/utils"
    "$HOME/.config/fastfetch/utils"
    "$_SCRIPT_DIR/utils"
    "$HOME/.config/fastfetch/logos"
)
UTILS_BASE=""
for c in "${CANDIDATES[@]}"; do
    if [[ -n "$c" && -d "$c" ]]; then
        UTILS_BASE="$c"
        break
    fi
done
if [[ -z "$UTILS_BASE" ]]; then
    echo "[ff-random] No se encontró utils/ ni logos/, lanzo fastfetch normal" >&2
    command fastfetch "$@"
    exit $?
fi

# ──1b. Capacidades gráficas del terminal ───────────────────────
# kitty: protocolo gráfico kitty (KITTY_WINDOW_ID o KITTY_PID o TERM=*-kitty*).
# chafa: imagen -> texto a color en CUALQUIER terminal (apt install chafa).
# Sin ninguno: solo ASCII (logo-type file), png/gif saldrían como basura.
HAS_KITTY=0
if [[ -n "${KITTY_WINDOW_ID:-}" || -n "${KITTY_PID:-}" || "${TERM:-}" == *kitty* || "${TERM_PROGRAM:-}" == *kitty* ]]; then
    HAS_KITTY=1
fi
HAS_CHAFA=0
command -v chafa >/dev/null 2>&1 && HAS_CHAFA=1
# Overrides manuales (para verificar cada tipo de logo)
[[ "${FF_FORCE_KITTY:-0}" == "1" ]] && HAS_KITTY=1
[[ "${FF_FORCE_CHAFA:-0}" == "1" ]] && HAS_CHAFA=1
if [[ "${FF_FORCE_ASCII:-0}" == "1" ]]; then
    HAS_KITTY=0; HAS_CHAFA=0
fi

# ──1c. Capacidades del BINARIO fastfetch ────────────────────────
# En Linux el tipo kitty necesita fastfetch compilado con imagemagick; sin
# eso fastfetch IGNORA la imagen y cae al logo builtin (siempre el mismo,
# ej. Debian). Si el binario no puede con imágenes, usamos chafa CLI
# (pre-render a ANSI) o ASCII: nunca el builtin fijo.
FF_FEATS="$(command fastfetch --list-features 2>/dev/null)"
FF_HAS_MAGICK=0
printf '%s' "$FF_FEATS" | grep -qi 'imagemagick' && FF_HAS_MAGICK=1
unset FF_FEATS
# En macOS/Windows/Android decodifica el framework del sistema (sin magick).
case "$(uname -s 2>/dev/null)" in
    Linux|*BSD|SunOS) : ;;       # requieren magick: FF_HAS_MAGICK manda
    *) FF_HAS_MAGICK=1 ;;        # framework propio: kitty viable sin magick
esac
# FF_KITTY_IMG = puedo mostrar imágenes de verdad con protocolo kitty
FF_KITTY_IMG=0
if (( HAS_KITTY )) && (( FF_HAS_MAGICK )); then FF_KITTY_IMG=1; fi
if [[ "${FF_FORCE_ASCII:-0}" == "1" ]]; then FF_KITTY_IMG=0; fi

_logo_type_for() { # $1 = extensión (cualquier mayúsculas)
    local e="$(printf '%s' "${1:-}" | tr '[:upper:]' '[:lower:]')"
    case "$e" in
        txt|ascii) printf 'file' ;;
        *)
            if (( FF_KITTY_IMG )); then printf 'kitty'
            elif (( HAS_CHAFA )); then printf 'chafa'
            else printf 'file'
            fi ;;
    esac
}

# Pre-render con chafa CLI a texto (cacheado).
# El fastfetch de Debian no trae soporte chafa compilado (--logo-type chafa
# cae al logo builtin), así que convertimos png/gif/jpg a arte ANSI y lo
# mostramos con --logo-type file. El cache evita re-renderizar cada fetch.
CHAFA_CACHE="${TMPDIR:-/tmp}/ff-random-chafa"
_chafa_render() { # $1 = imagen -> imprime ruta del txt cacheado o falla
    local src="$1" key cache w h
    w="${LOGO_W_CUR:-$LOGO_W}"
    h="${LOGO_H_CUR:-$LOGO_H}"
    command -v chafa >/dev/null 2>&1 || return 1
    command -v md5sum >/dev/null 2>&1 || return 1
    mkdir -p "$CHAFA_CACHE" 2>/dev/null || return 1
    key="$(printf '%s|%sx%s|v3' "$src" "$w" "$h" | md5sum | cut -d' ' -f1)"
    cache="$CHAFA_CACHE/$key.txt"
    if [[ ! -s "$cache" || "$src" -nt "$cache" ]]; then
        if ! chafa --format symbols --symbols block --colors full --animate off --size "${w}x${h}" "$src" >"$cache" 2>/dev/null; then
            chafa --format symbols --symbols block --colors full --size "${w}x${h}" "$src" >"$cache" 2>/dev/null || return 1
        fi
        [[ -s "$cache" ]] || return 1
    fi
    printf '%s' "$cache"
}

# Normaliza texto/ANSI a un temporal acotado (solo agrega, no toca originales).
# Regla única: nada supera LOGO_W columnas x LOGO_H líneas.
# - Quita \r (los sprites de colorscripts vienen con CRLF).
# - Limita alto con head (los small/ ~19 líneas salen completos, large/ ~36 se recortan).
# - Limita ancho SOLO si no hay secuencias ANSI: cortar bytes/caracteres a mitad
#   rompe UTF-8 (braille/bloques) y deja basura. El ancho de los ANSI lo recorta
#   fastfetch con logo.width del config (40).
_normalize_text() { # $1 = src  $2 = max_w  $3 = max_h -> imprime ruta del temporal normalizado
    local src="$1" max_w="${2:-$LOGO_W}" max_h="${3:-$LOGO_H}" tmp
    tmp="$(mktemp "${TMPDIR:-/tmp}/ff-random-txt.XXXXXX")"
    if command -v python3 >/dev/null 2>&1; then
        # Solo render (no toca el asset):
        # - ASCII plano: escala proporcional al lienzo S sin recortar contenido
        #   ni romper UTF-8, y centra en el lienzo.
        # - Colorscripts ANSI (pokémon): NO escalar ni cortar. Se conserva el
        #   color real (fg y bg por celda) y se re-emite con escapes completos
        #   por celda (fg/bg explícitos) para no perder colores entre filas.
        python3 - "$src" "$max_w" "$max_h" > "$tmp" <<'PY'
import sys, re, unicodedata

SGR = re.compile(r'\x1b\[([0-9;]*)m')

def is_blank(ch):
    return ch in (' ', '\u2800', '\u00a0', '\u200b', '\u200a', '\u2009') or unicodedata.category(ch) == 'Zs'

def cell_width(ch):
    if unicodedata.combining(ch):
        return 0
    return 2 if unicodedata.east_asian_width(ch) in ('W', 'F') else 1

def apply_sgr(params, fg, bg):
    nums = params.split(';') if params else ['0']
    i = 0
    while i < len(nums):
        p = nums[i] or '0'
        n = int(p) if p.isdigit() else 0
        if n == 0:
            fg, bg = '', ''
        elif n == 39:
            fg = ''
        elif n == 49:
            bg = ''
        elif 30 <= n <= 37 or 90 <= n <= 97:
            fg = str(n)
        elif 40 <= n <= 47 or 100 <= n <= 107:
            bg = str(n)
        elif n in (38, 48):
            target = 'fg' if n == 38 else 'bg'
            if i + 2 < len(nums) and nums[i+1] == '5':
                val = f'{n};5;{nums[i+2]}'
                i += 2
            elif i + 4 < len(nums) and nums[i+1] == '2':
                val = f'{n};2;{nums[i+2]};{nums[i+3]};{nums[i+4]}'
                i += 4
            else:
                val = str(n)
                i += 1
            if target == 'fg':
                fg = val
            else:
                bg = val
        i += 1
    return fg, bg

def emit_state(cur, nxt):
    # devuelve (secuencias, nuevo_cur) para pasar de cur=(fg,bg) a nxt=(fg,bg)
    out = []
    cf, cb = cur
    nf, nb = nxt
    if cf != nf:
        out.append('\x1b[' + (nf if nf else '39') + 'm')
    if cb != nb:
        out.append('\x1b[' + (nb if nb else '49') + 'm')
    return ''.join(out), nxt

src, max_w, max_h = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
text = open(src, encoding='utf-8', errors='replace').read().replace('\r', '')
has_ansi = bool(SGR.search(text))
fg = bg = ''
grid = []
for line in text.split('\n'):
    row = []
    pos = 0
    for m in SGR.finditer(line):
        for ch in line[pos:m.start()]:
            row.extend([(ch, (fg, bg))] * max(1, cell_width(ch)))
        fg, bg = apply_sgr(m.group(1), fg, bg)
        pos = m.end()
    for ch in line[pos:]:
        row.extend([(ch, (fg, bg))] * max(1, cell_width(ch)))
    grid.append(row)

# recortar bordes vacíos (espacios / braille vacío), conservando bloques coloreados
while grid and all(is_blank(c) for c, _ in grid[0]):
    grid.pop(0)
while grid and all(is_blank(c) for c, _ in grid[-1]):
    grid.pop()
if grid:
    W = max(len(r) for r in grid)
    grid = [r + [(' ', ('', ''))] * (W - len(r)) for r in grid]
    while W > 0 and all(is_blank(r[0][0]) for r in grid):
        for r in grid:
            r.pop(0)
        W -= 1
    while W > 0 and all(is_blank(r[-1][0]) for r in grid):
        for r in grid:
            r.pop()
        W -= 1
H = len(grid) if grid else 0
if W == 0 or H == 0:
    sys.stdout.write('\n' * max_h)
    sys.exit(0)

if has_ansi:
    # Sin re-muestreo ni corte: se conservan los pares half-block intactos.
    sampled = grid
    Wc = min(max_w, W)
    Hc = min(max_h, H)
else:
    f = min(1.0, max_w / W, max_h / H)
    nw, nh = max(1, int(round(W * f))), max(1, int(round(H * f)))
    sampled = []
    for j in range(nh):
        row = grid[min(H - 1, (j * H) // nh)]
        sampled.append([row[min(W - 1, (i * W) // nw)] for i in range(nw)])
    Wc, Hc = nw, nh

# centrar en el lienzo S con espacios sin color
ox = max(0, (max_w - Wc) // 2)
oy = max(0, (max_h - len(sampled)) // 2)
canvas = [[(' ', ('', '')) for _ in range(max_w)] for _ in range(max_h)]
for j, row in enumerate(sampled[:max_h]):
    for i, cell in enumerate(row[:max_w]):
        if 0 <= ox + i < max_w:
            canvas[oy + j][ox + i] = cell

out = []
for row in canvas:
    cur = ('', '')
    parts = []
    for ch, st in row:
        esc, cur = emit_state(cur, st)
        parts.append(esc + ch)
    if cur != ('', ''):
        parts.append('\x1b[0m')
    line = ''.join(parts)
    # limpiar espacios finales sin color al final de la línea
    if has_ansi:
        # quitar trailing de espacios seguidos de reset si solo hay espacios
        parts = []
        cur = ('', '')
        # encontrar índice del último char no-blanco para cortar antes de su trailing
        last_nb = max((idx for idx, (ch, _) in enumerate(row) if not is_blank(ch)), default=-1)
        cur = ('', '')
        for ch, st in row[:last_nb + 1]:
            esc, cur = emit_state(cur, st)
            parts.append(esc + ch)
        parts.append('\x1b[0m')
        out.append(''.join(parts))
    else:
        out.append(line.rstrip())
sys.stdout.write('\n'.join(out) + '\n')
PY
    else
        cp -- "$src" "$tmp"
    fi
    [[ -s "$tmp" ]] || cp -- "$src" "$tmp"
    printf '%s' "$tmp"
}

# Fija LOGO_SOURCE/LOGO_TYPE para una ruta elegida, con chafa si aplica.
# Usa LOGO_W_CUR/LOGO_H_CUR (tamaño de render actual según categoría).
_apply_logo() { # $1 = ruta elegida
    local w="${LOGO_W_CUR:-$LOGO_W}" h="${LOGO_H_CUR:-$LOGO_H}"
    # Sin extensión = sprite de colorscripts / arte ANSI -> normalizar + file-raw
    # (file-raw: sin reemplazo de placeholders $[1-9], las secuencias quedan intactas).
    if [[ "${1##*/}" != *.* ]]; then
        LOGO_SOURCE="$(_normalize_text "$1" "$w" "$h")"
        LOGO_TYPE="file-raw"
        return 0
    fi
    local e="$(printf '%s' "${1##*.}" | tr '[:upper:]' '[:lower:]')"
    LOGO_SOURCE="$1"
    LOGO_TYPE="$(_logo_type_for "$e")"
    # txt/ascii: normalizar tamaño (se mantiene type file para los $1..$9 de color).
    case "$e" in
        txt|ascii|ans|nfo) LOGO_SOURCE="$(_normalize_text "$1" "$w" "$h")" ;;
    esac
    if (( ! FF_KITTY_IMG )) && (( HAS_CHAFA )); then
        case "$e" in
            png|jpg|jpeg|webp|gif)
                local r
                if r="$(_chafa_render "$1")"; then
                    LOGO_SOURCE="$r"
                    LOGO_TYPE="file"
                fi
                ;;
        esac
    fi
}

# ──2. Config base (CONFIG ÚNICA) ──────────────────────────────
FF_BIN="$(command -v fastfetch)"
BASE_CONFIG=""
for cfg in "$HOME/.config/fastfetch/config.jsonc" "$_SCRIPT_DIR/fastfetch/config.jsonc"; do
    if [[ -f "$cfg" ]]; then BASE_CONFIG="$cfg"; break; fi
done

# Sizing por tipo de logo (solo render). TODO en tamaño S.
# Los colorscripts "large" no entran al pool: sus bloques half-block se
# deforman al reducirlos; se usan los "small" que caben nativos en S.
LOGO_W_IMG="$LOGO_W"
LOGO_H_IMG="$LOGO_H"
LOGO_W_TXT="$LOGO_W"
LOGO_H_TXT="$LOGO_H"
LOGO_W_CS_SMALL="$LOGO_W"
LOGO_H_CS_SMALL="$LOGO_H"
LOGO_W_CS_LARGE="$LOGO_W"
LOGO_H_CS_LARGE="$LOGO_H"

# ──2b. Animación de gif solo si fastfetch la soporta (>= 2.69) ──
# El flag --logo-animation-frame / clave animationFrame no existe en
# versiones viejas (Debian trixie trae 2.40.4): pasarla rompería la llamada.
# 0 = reproducir animación en kitty; sin flag el gif sale fijo (frame 1).
FF_ANIM_ARGS=()
_FF_VER="$(command fastfetch --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+' | head -n 1)"
if [[ "$_FF_VER" =~ ^([0-9]+)\.([0-9]+)$ ]]; then
    if (( BASH_REMATCH[1] > 2 || (BASH_REMATCH[1] == 2 && BASH_REMATCH[2] >= 69) )); then
        FF_ANIM_ARGS=(--logo-animation-frame 0)
    fi
fi
unset _FF_VER

# Flags propias (se consumen aquí, no se pasan a fastfetch)
DEBUG=0
STATS_ONLY=0
_FF_ARGS=()
for a in "$@"; do
    case "$a" in
        --debug) DEBUG=1 ;;
        --pool-stats) STATS_ONLY=1 ;;
        *) _FF_ARGS+=("$a") ;;
    esac
done
set -- "${_FF_ARGS[@]:-}"

# Si el usuario ya pidió un logo explícito, no aleatorizar
for a in "$@"; do
    case "$a" in
        --logo|--logo-type|--logo-position|-l) command fastfetch "$@"; exit $? ;;
        --logo=*|--logo-type=*)                command fastfetch "$@"; exit $? ;;
    esac
done

# ──3. Construir pool: pngs + gifs + ascii + videos + colorscripts ──
shopt -s nullglob nocaseglob
IMGS=("$UTILS_BASE"/icons/*.png "$UTILS_BASE"/icons/*.jpg "$UTILS_BASE"/icons/*.jpeg "$UTILS_BASE"/icons/*.webp)
GIFS=("$UTILS_BASE"/gifs/*.gif)
VIDS=("$UTILS_BASE"/videos/*.mp4 "$UTILS_BASE"/videos/*.mkv "$UTILS_BASE"/videos/*.webm "$UTILS_BASE"/videos/*.mov)
# ASCII: resolver el nombre real del dir (ASCII/ en el repo) UNA vez.
# (Antes había dos globs ASCII/*.txt + ascii/*.txt que con nocaseglob
#  duplicaban el pool, y en Linux la mitad eran rutas fantasma.)
_TXTS_DIR=""
for _d in ASCII ascii; do
    if [[ -d "$UTILS_BASE/$_d" ]]; then _TXTS_DIR="$UTILS_BASE/$_d"; break; fi
done
TXTS=()
[[ -n "$_TXTS_DIR" ]] && TXTS=("$_TXTS_DIR"/*.txt)
# Compat: estructura vieja ~/.config/fastfetch/logos/[0-9]*.png
LEGACY=("$UTILS_BASE"/[0-9]*.png "$UTILS_BASE"/*.png "$UTILS_BASE"/*.gif)
shopt -u nocaseglob
# Sin protocolo kitty viable ni chafa no hay forma de mostrar png/gif/video
# (saldrían como basura binaria o caerían al builtin fijo) -> solo ASCII.
# Solución: instala chafa (tools.sh ya lo hace: sudo apt install chafa)
# o usa kitty con un fastfetch con imagemagick. Con chafa las imágenes se
# pre-renderizan a ANSI y SÍ salen.
if (( ! FF_KITTY_IMG )) && (( ! HAS_CHAFA )); then
    IMGS=(); GIFS=(); VIDS=(); LEGACY=()
    if (( DEBUG || STATS_ONLY )); then
        echo "[ff-random] sin kitty-viable ni chafa: png/gif/video excluidos. Instala chafa o usa kitty." >&2
    fi
fi
# Filtrar enlaces rotos / vacíos / directorios por categoría
for arr in IMGS GIFS VIDS TXTS LEGACY; do
    # shellcheck disable=SC1087
    eval "TMP=(); for f in \"\${${arr}[@]}\"; do [[ -f \"\$f\" && -s \"\$f\" ]] && TMP+=(\"\$f\"); done; ${arr}=(\"\${TMP[@]}\")"
done
# Dedup (nocaseglob puede duplicar ASCII/*.txt + ascii/*.txt).
for arr in IMGS GIFS VIDS TXTS LEGACY; do
    # shellcheck disable=SC1087
    eval "TMP=(); unset _SEEN; declare -A _SEEN=(); for f in \"\${${arr}[@]}\"; do [[ -z \"\${_SEEN[\"\$f\"]:-}\" ]] && { TMP+=(\"\$f\"); _SEEN[\"\$f\"]=1; }; done; ${arr}=(\"\${TMP[@]}\")"
done
# CS (pokémon/colorscripts): SOLO sprites que caben nativos en S (30x14), sin
# escalar ni recortar (no se deforman). Cacheado por (W,H + mtimes) para no
# re-escanear miles de sprites en cada invocación.
CS=()
if command -v python3 >/dev/null 2>&1; then
    _CS_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/ff-random"
    mkdir -p "$_CS_CACHE_DIR" 2>/dev/null || _CS_CACHE_DIR="${TMPDIR:-/tmp}"
    _CS_FIT_CACHE="$_CS_CACHE_DIR/cs-fit-${LOGO_W}x${LOGO_H}.list"
    _rebuild_cs=1
    if [[ -s "$_CS_FIT_CACHE" ]]; then
        _rebuild_cs=0
        for _d in "$UTILS_BASE"/colorscripts/small/regular "$UTILS_BASE"/colorscripts/small/shiny "$UTILS_BASE"/colorscripts/small; do
            [[ -d "$_d" && "$_d" -nt "$_CS_FIT_CACHE" ]] && { _rebuild_cs=1; break; }
        done
    fi
    if (( _rebuild_cs )); then
        shopt -s nullglob
        _CS_CANDIDATES=(
            "$UTILS_BASE"/colorscripts/small/regular/*
            "$UTILS_BASE"/colorscripts/small/shiny/*
        )
        shopt -u nullglob
        _FIT="$(printf '%s\n' "${_CS_CANDIDATES[@]}" | python3 -c 'import sys, re, unicodedata
w, h = int(sys.argv[1]), int(sys.argv[2])
ansi = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")
def is_blank(ch):
    return ch in (" ", "\u2800", "\u00a0") or unicodedata.category(ch) == "Zs"
for line in sys.stdin:
    p = line.rstrip("\n")
    if not p:
        continue
    try:
        raw = open(p, encoding="utf-8", errors="replace").read().replace("\r", "")
    except OSError:
        continue
    rows = [ansi.sub("", l) for l in raw.split("\n")]
    while rows and rows[-1].strip(" \u2800\u00a0") == "":
        rows.pop()
    while rows and rows[0].strip(" \u2800\u00a0") == "":
        rows.pop(0)
    if not rows:
        continue
    max_w_row = max(len(r) for r in rows)
    rows = [r.ljust(max_w_row) for r in rows]
    left = max_w_row
    right = -1
    for r in rows:
        for i, ch in enumerate(r):
            if not is_blank(ch):
                if i < left: left = i
                if i > right: right = i
    bbox_w = (right - left + 1) if right >= left else 0
    bbox_h = len(rows)
    if bbox_w <= w and bbox_h <= h:
        print(p)
' "$LOGO_W" "$LOGO_H")"
        printf '%s\n' "$_FIT" > "$_CS_FIT_CACHE" 2>/dev/null || true
        unset _CS_CANDIDATES
    else
        _FIT="$(<"$_CS_FIT_CACHE")"
    fi
    while IFS= read -r _f; do [[ -n "$_f" ]] && CS+=("$_f"); done <<< "$_FIT"
    unset _FIT _CS_CACHE_DIR _CS_FIT_CACHE _rebuild_cs _d
fi

# Categorías no vacías (balancea png/gif/txt/video/colorscripts en vez de
# puro peso por cantidad: con sorteo global puro los 5000+ sprites saldrían el 84%).
CATS=()
(( ${#IMGS[@]} > 0 )) && CATS+=("IMGS")
(( ${#GIFS[@]} > 0 )) && CATS+=("GIFS")
(( ${#VIDS[@]} > 0 )) && CATS+=("VIDS")
(( ${#TXTS[@]} > 0 )) && CATS+=("TXTS")
(( ${#CS[@]} > 0 )) && CATS+=("CS")
(( ${#LEGACY[@]} > 0 )) && CATS+=("LEGACY")
POOL=("${IMGS[@]}" "${GIFS[@]}" "${VIDS[@]}" "${TXTS[@]}" "${CS[@]}" "${LEGACY[@]}")

# Diagnóstico: conteos por categoría (verifica que png/gif entran al sorteo)
if (( STATS_ONLY || DEBUG )); then
    echo "[ff-random] utils=$UTILS_BASE kitty=$HAS_KITTY magick=$FF_HAS_MAGICK kitty-img=$FF_KITTY_IMG chafa=$HAS_CHAFA (medida ${LOGO_W}x${LOGO_H})" >&2
    echo "[ff-random] pool: IMGS=${#IMGS[@]} GIFS=${#GIFS[@]} VIDS=${#VIDS[@]} TXTS=${#TXTS[@]} CS=${#CS[@]} LEGACY=${#LEGACY[@]} TOTAL=${#POOL[@]}" >&2
    if (( STATS_ONLY )); then exit 0; fi
fi

if (( ${#POOL[@]} == 0 )); then
    echo "[ff-random] Pool vacío en $UTILS_BASE, lanzo fastfetch normal" >&2
    echo "[ff-random] Busqué utils en: ${CANDIDATES[*]}" >&2
    echo "[ff-random] Revisa FF_UTILS_DIR o re-corre install.sh" >&2
    if [[ -n "$BASE_CONFIG" ]]; then command fastfetch --config "$BASE_CONFIG" "$@"; exit $?
    else command fastfetch "$@"; exit $?; fi
fi

# ──4. Pick sin repetir (bolsa/shuffle-bag persistente) ────────
# Cada asset sale al menos 1 vez antes de repetirse. Nunca repite el inmediato
# anterior (ni al cruzar el borde de ciclo). Estado en ~/.cache/ff-random/.
_pick_from() { # $1 = nombre de array (fallback legacy)
    local arr_name="$1" len idx
    eval "len=\${#${arr_name}[@]}"
    (( len == 0 )) && return 1
    if command -v shuf >/dev/null 2>&1; then
        eval "printf '%s\n' \"\${${arr_name}[@]}\" | shuf -n 1"
    else
        idx=$(( RANDOM % len ))
        eval "printf '%s' \"\${${arr_name}[${idx}]}\""
    fi
}

_pick_bag() { # lee candidatos por stdin (1 por línea), scope=$1
    local scope="$1" cache_dir bag lastf tmp tmpcands
    cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/ff-random"
    mkdir -p "$cache_dir" 2>/dev/null || cache_dir="${TMPDIR:-/tmp}"
    bag="$cache_dir/bag-${scope}.list"
    lastf="$cache_dir/last-${scope}.txt"
    tmp="$cache_dir/.bag-${scope}.tmp.$$"
    tmpcands="$cache_dir/.cands-${scope}.tmp.$$"
    cat > "$tmpcands"

    if command -v python3 >/dev/null 2>&1; then
        python3 - "$bag" "$lastf" "$tmp" "$tmpcands" <<'PY'
import sys, os, random
bagf, lastf, tmpf, candsf = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
cands = [l.rstrip('\n') for l in open(candsf, encoding='utf-8', errors='replace') if l.rstrip('\n')]
seen = set(cands)
if not cands:
    sys.exit(1)
bag = []
if os.path.exists(bagf):
    with open(bagf, encoding='utf-8', errors='replace') as f:
        bag = [l.rstrip('\n') for l in f if l.rstrip('\n') in seen]
last = ''
if os.path.exists(lastf):
    try:
        last = open(lastf, encoding='utf-8', errors='replace').read().strip()
    except OSError:
        last = ''
# rellenar bolsa cuando se vacía (nuevo ciclo)
if not bag:
    bag = list(cands)
    random.shuffle(bag)
    if len(bag) > 1 and bag[0] == last:
        j = random.randrange(1, len(bag))
        bag[0], bag[j] = bag[j], bag[0]
# no repetir el inmediato anterior
if len(bag) > 1 and bag[0] == last:
    bag[0], bag[1] = bag[1], bag[0]
pick = bag.pop(0)
try:
    with open(tmpf, 'w', encoding='utf-8') as f:
        for x in bag:
            f.write(x + '\n')
    os.replace(tmpf, bagf)
    with open(lastf, 'w', encoding='utf-8') as f:
        f.write(pick + '\n')
except OSError:
    pass
print(pick)
PY
        rm -f "$tmpcands"
        return $?
    fi

    # Fallback sin python3: evitar solo el inmediato anterior
    local last="" pick=""
    [[ -f "$lastf" ]] && last="$(<"$lastf")"
    if command -v shuf >/dev/null 2>&1; then
        pick="$(grep -vxF -- "$last" 2>/dev/null | shuf -n 1)"
        [[ -z "$pick" ]] && pick="$(shuf -n 1)"
    else
        pick="$(cat)"
        pick="$(printf '%s\n' "$pick" | tail -n 1)"
    fi
    printf '%s\n' "$pick" > "$lastf" 2>/dev/null || true
    printf '%s' "$pick"
    rm -f "$tmpcands"
}

PICK=""
CHOSEN_CAT=""
# FF_CATEGORY fuerza una categoría (para verificar que cada tipo se ve bien):
#   FF_CATEGORY=IMGS fastfetch | FF_CATEGORY=GIFS fastfetch | TXTS | CS | VIDS
if [[ -n "${FF_CATEGORY:-}" ]]; then
    case "${FF_CATEGORY^^}" in
        IMGS|GIFS|VIDS|TXTS|CS|LEGACY)
            _SCOPE="cat-${FF_CATEGORY^^}"
            _CAND=()
            eval "_CAND=(\"\${${FF_CATEGORY^^}[@]}\")"
            if (( ${#_CAND[@]} > 0 )); then
                PICK="$(printf '%s\n' "${_CAND[@]}" | _pick_bag "$_SCOPE")"
            fi
            unset _SCOPE _CAND
            ;;
        *) echo "[ff-random] FF_CATEGORY inválida: $FF_CATEGORY (IMGS|GIFS|VIDS|TXTS|CS)" >&2 ;;
    esac
fi
if [[ -z "$PICK" ]]; then
    if (( ${#POOL[@]} > 0 )); then
        PICK="$(printf '%s\n' "${POOL[@]}" | _pick_bag "all")"
    fi
fi

EXT="${PICK##*.}"
EXT="$(printf '%s' "$EXT" | tr '[:upper:]' '[:lower:]')"

# Tamaño de render según categoría (solo render; no toca assets).
# - TXT/IMG/GIF: tamaño S base.
# - CS (colorscripts "pokémon"): small cabe en S; large se muestra un poco
#   más grande para legibilidad pero sigue acotado.
LOGO_W_CUR="$LOGO_W"
LOGO_H_CUR="$LOGO_H"
case "${CHOSEN_CAT:-}" in
    CS)
        if [[ "$PICK" == *"/colorscripts/large/"* ]]; then
            LOGO_W_CUR="$LOGO_W_CS_LARGE"; LOGO_H_CUR="$LOGO_H_CS_LARGE"
        else
            LOGO_W_CUR="$LOGO_W_CS_SMALL"; LOGO_H_CUR="$LOGO_H_CS_SMALL"
        fi
        ;;
    TXTS) LOGO_W_CUR="$LOGO_W_TXT"; LOGO_H_CUR="$LOGO_H_TXT" ;;
    IMGS|GIFS|VIDS|LEGACY) LOGO_W_CUR="$LOGO_W_IMG"; LOGO_H_CUR="$LOGO_H_IMG" ;;
esac
# Si se forzó FF_CATEGORY, inferir sizing.
if [[ -n "${FF_CATEGORY:-}" && -z "${CHOSEN_CAT:-}" ]]; then
    case "${FF_CATEGORY^^}" in
        CS)
            if [[ "$PICK" == *"/colorscripts/large/"* ]]; then
                LOGO_W_CUR="$LOGO_W_CS_LARGE"; LOGO_H_CUR="$LOGO_H_CS_LARGE"
            else
                LOGO_W_CUR="$LOGO_W_CS_SMALL"; LOGO_H_CUR="$LOGO_H_CS_SMALL"
            fi ;;
        TXTS) LOGO_W_CUR="$LOGO_W_TXT"; LOGO_H_CUR="$LOGO_H_TXT" ;;
        *) LOGO_W_CUR="$LOGO_W_IMG"; LOGO_H_CUR="$LOGO_H_IMG" ;;
    esac
fi

# Tipo de logo según extensión + capacidades del terminal
# (con chafa las imágenes se pre-renderizan a texto cacheado)
_apply_logo "$PICK"

# ──5. Videos: extraer thumbnail con ffmpeg ────────────────────
# fastfetch no reproduce video, así que mostramos el primer frame en kitty.
case "$EXT" in
    mp4|mkv|webm|mov|avi)
        THUMB="${TMPDIR:-/tmp}/ff-random-thumb-$UID.png"
        if command -v ffmpeg >/dev/null 2>&1; then
            if ffmpeg -y -loglevel error -i "$PICK" -vframes 1 "$THUMB" 2>/dev/null && [[ -s "$THUMB" ]]; then
                _apply_logo "$THUMB"
            else
                echo "[ff-random] ffmpeg no pudo extraer frame de $PICK, elijo otro" >&2
                # reintento simple con imagen fija
                IMGS=()
                for f in "${POOL[@]}"; do
                    case "${f##*.}" in [Pp][Nn][Gg]|[Jj][Pp][Gg]|[Gg][Ii][Ff]|[Tt][Xx][Tt]) IMGS+=("$f") ;; esac
                done
                if (( ${#IMGS[@]} > 0 )); then
                    _apply_logo "${IMGS[$(( RANDOM % ${#IMGS[@]} ))]}"
                else
                    LOGO_SOURCE="$PICK"
                fi
            fi
        else
            echo "[ff-random] ffmpeg no instalado, omito video $PICK (sudo apt install ffmpeg)" >&2
            IMGS=()
            for f in "${POOL[@]}"; do
                case "${f##*.}" in [Pp][Nn][Gg]|[Jj][Pp][Gg]|[Gg][Ii][Ff]|[Tt][Xx][Tt]) IMGS+=("$f") ;; esac
            done
            if (( ${#IMGS[@]} > 0 )); then
                _apply_logo "${IMGS[$(( RANDOM % ${#IMGS[@]} ))]}"
            fi
        fi
        ;;
esac

# ──6. Mantener symlink current para `fastfetch` sin wrapper ──
mkdir -p "$HOME/.config/fastfetch/logos" 2>/dev/null || true
ln -sf "$LOGO_SOURCE" "$HOME/.config/fastfetch/logos/current" 2>/dev/null || true
case "$EXT" in
    png|jpg|jpeg|webp|gif) ln -sf "$LOGO_SOURCE" "$HOME/.config/fastfetch/logos/current.png" 2>/dev/null || true ;;
esac

# ──7. Ejecutar (command evita recursión con function fastfetch) ─
# Pasamos width/height por CLI para respetar el sizing por categoría (S).
# (la config queda como default S; el CLI la sobreescribe solo en esta llamada)
FF_SIZE_ARGS=(--logo-width "${LOGO_W_CUR:-$LOGO_W}" --logo-height "${LOGO_H_CUR:-$LOGO_H}")
if (( DEBUG )); then
    echo "[ff-random] DEBUG pick=$PICK" >&2
    echo "[ff-random] DEBUG type=$LOGO_TYPE source=$LOGO_SOURCE" >&2
    echo "[ff-random] DEBUG config=${BASE_CONFIG:-<default>} (logo ${LOGO_W_CUR:-$LOGO_W}x${LOGO_H_CUR:-$LOGO_H})" >&2
    exit 0
fi
if [[ -n "$BASE_CONFIG" ]]; then
    command fastfetch --config "$BASE_CONFIG" --logo-type "$LOGO_TYPE" --logo "$LOGO_SOURCE" "${FF_SIZE_ARGS[@]}" "${FF_ANIM_ARGS[@]}" "$@"
    exit $?
else
    command fastfetch --logo-type "$LOGO_TYPE" --logo "$LOGO_SOURCE" "${FF_SIZE_ARGS[@]}" "${FF_ANIM_ARGS[@]}" "$@"
    exit $?
fi
