# shell-workflow

[![Bash](https://img.shields.io/badge/Bash-4%2B-4eaa25?logo=gnu-bash&logoColor=white)](https://www.gnu.org/software/bash/)
[![Arch](https://img.shields.io/badge/Arch-linux-1794d0?logo=archlinux&logoColor=white)](https://archlinux.org/)
[![Debian](https://img.shields.io/badge/Debian-linux-a80030?logo=debian&logoColor=white)](https://debian.org/)

Dotfiles de terminal para **Arch** y **Debian**: tmux, starship, kitty, cava,
fastfetch y un `.bashrc` completo. El instalador es interactivo: pregunta si
quieres instalar las herramientas (`tools.sh`) y, archivo por archivo, si
deseas sobrescribir los que ya existan. Nunca borra nada sin preguntar y hace
backup de `.bashrc`.

## Instalación

### Rápida (curl)

Instala (clona el repo en `~/.local/share/shell-workflow` y ejecuta el instalador):

```sh
curl -fsSL https://raw.githubusercontent.com/Maurux01/shell-workflow/main/setup.sh | bash -s -- install -- --no-sudo --skip-tools --yes
```

> Al usar `curl … | bash` no hay TTY para preguntas, por eso se pasan flags.
> Quita `--skip-tools` si quieres que también instale herramientas (pedirá `sudo`).
> Puedes cambiar el destino con `SHELL_WORKFLOW_DIR` y la rama con `SHELL_WORKFLOW_REF`.

Si quieres el instalador interactivo (recomendado), clona y ejecútalo en tu terminal:

```sh
git clone --depth 1 https://github.com/Maurux01/shell-workflow.git
cd shell-workflow
chmod +x install.sh tools.sh
./install.sh
```

También puedes ejecutarlo sin clonar previamente, conservando la interactividad:

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/Maurux01/shell-workflow/main/install.sh)
```

Sin permisos `sudo`, instala solo las configuraciones:

```sh
./install.sh --no-sudo --skip-tools --yes
```

## Opciones

| Opción | Descripción |
| --- | --- |
| `-h`, `--help` | Muestra la ayuda (sale del código cabecera del script). |
| `-y`, `--yes`, `--force` | Acepta todo: instala herramientas y sobrescribe sin preguntar. |
| `--no-sudo` | No exige `sudo`. Solo copia configs; útil cuando el usuario no tiene permisos. |
| `--with-tools` | Ejecuta `tools.sh` sin preguntar (necesita `sudo`). |
| `--skip-tools`, `--no-tools` | No ejecuta `tools.sh`; solo copia configs. |
| `--only=MOD1,MOD2` | Instala solo esos módulos. Válidos: `tools`, `tmux`, `starship`, `kitty`, `cava`, `fastfetch`, `randomizer`, `bashrc`. |

`sudo` se pide **una sola vez** al inicio, y solo si va a ejecutarse
`tools.sh`. Con `--no-sudo`, `--skip-tools` o un `--only=` que no incluya
`tools`, el instalador no lo solicita.

Cuando un archivo ya existe y difiere, preguntará:

- `s` → sobrescribir;
- `n` → saltar ese archivo;
- `c` → cancelar todo el resto.

Con `--yes`, todas esas respuestas se asumen `s`.

## Qué instala

| Módulo | Destino |
| --- | --- |
| `tmux/` | `~/.tmux.conf` (y cualquier otro archivo de la carpeta, en `$HOME`). |
| `starship/` | `~/.config/starship.toml`. |
| `kitty/` | `~/.config/kitty/kitty.conf`. |
| `cava/` | `~/.config/cava/config`. |
| `fastfetch/` | `~/.config/fastfetch/config.jsonc` (config del repo, tamaño S 30x14 para el logo). |
| `utils/` | `~/.config/fastfetch/utils/` + un árbol de symlinks en `~/.config/fastfetch/logos/utils/` para mezclar PNG/GIF/ASCII sin duplicar archivos. |
| `randomizer.sh` | `~/.local/bin/ff-random`. |
| `.bashrc` | Reemplaza `~/.bashrc`; el anterior se guarda en `~/.bashrc.bak`. |

`tools.sh` (opcional) instala desde los repositorios oficiales: fzf, starship,
tmux, fastfetch, yazi (Arch) / lf (Debian), pipes.sh, cmatrix, tty-clock, cbonsai, nyancat, sl, hollywood, nsnake, ninvaders, bastet, nudoku, asciinema,
figlet, lolcat, chafa, TPM (`~/.tmux/plugins/tpm`), fuentes y completion de
bash. También instala (instaladores oficiales/binarios): terminal-browser,
SDKMAN!, spotify-tui (release GitHub) y ytm-player (vía pipx). También
instala OBS Studio (`obs-studio`), Xournal++ (`xournalpp`), lenguajes (Java,
Lua, Node.js/npm, Bash, PowerShell desde repos; Bun vía instalador oficial),
herramientas full-stack (posting, atac, xh/httpie, harlequin, pgcli/mycli/litecli,
lazydocker, k9s, dive, fx, yq, grpcurl, glow, lazygit, lazysql, etc.) y apps (Insomnia, Discord,
DBeaver). En Debian no instala la fuente Nerd por no estar en `apt`.

## Ejemplos

```sh
# Interactivo completo: pregunta por tools.sh y por cada sobrescritura
./install.sh

# Solo configs, sin sudo y sin preguntas
./install.sh --no-sudo --skip-tools --yes

# Solo fastfetch y el randomizer
./install.sh --no-sudo --skip-tools --yes --only=fastfetch,randomizer

# Instalado desde i3dots (kitty queda fuera porque i3dots ya gestiona esa config)
./install.sh --no-sudo --skip-tools --yes \
  --only=tmux,starship,cava,fastfetch,bashrc,randomizer
```

Tras instalar:

```sh
source ~/.bashrc
fastfetch                     # cada llamada rota logo PNG/GIF/ASCII
```

Dentro de tmux, pulsa `Ctrl+b` y luego `I` para instalar los plugins de TPM.

## Fastfetch / randomizer

`ff-random` (`randomizer.sh`) elige un logo al azar en cada llamada de `fastfetch`/`ff`
y lo renderiza según la capacidad del terminal:

- **kitty** (con soporte gráfico): protocolo kitty para imágenes/gifs.
- **chafa**: pre-render a ANSI a color (funciona en cualquier terminal).
- **fallback**: ASCII/`file` (nunca basura binaria).

Categorías del pool: `IMGS` (png/jpg/webp), `GIFS`, `TXTS` (ASCII), `CS` (colorscripts/pokémon), `VIDS` (thumbnail con `ffmpeg`).

Comportamiento clave:

- **Tamaño S (30x14)**: todos los logos se renderizan en un lienzo pequeño para no romper el layout. No se modifican los assets.
- **Pokémon/colorscripts**: se muestran solo sprites `small` que caben nativos en 30x14 (sin reescalar, para no deformar); el filtro se cachea en `~/.cache/ff-random/`.
- **Sin repeticiones**: bolsa aleatoria persistente (`~/.cache/ff-random/bag-*.list`). Cada asset sale al menos una vez antes de repetirse y no se repite en la llamada siguiente (ni al cambiar de ciclo). Bolsa separada por `FF_CATEGORY`.
- Los ASCII se escalan/centran por render (sin recortar contenido) para que quepan en S.

Variables útiles:

```sh
FF_CATEGORY=IMGS fastfetch     # fuerza categoría: IMGS|GIFS|TXTS|CS|VIDS
FF_FORCE_KITTY=1 fastfetch     # forzar modo kitty
FF_FORCE_CHAFA=1 fastfetch     # forzar chafa
FF_FORCE_ASCII=1 fastfetch     # solo ASCII
FF_UTILS_DIR=~/ruta/utils ff-random --pool-stats   # ver pool
ff-random --debug              # ver pick/tipo sin ejecutar fastfetch
```

## Desinstalación

### Rápida (curl)

```sh
curl -fsSL https://raw.githubusercontent.com/Maurux01/shell-workflow/main/setup.sh | bash -s -- uninstall -- --yes
```

Esto restaura `~/.bashrc` desde `~/.bashrc.bak` (si existe), elimina las configs
instaladas (`tmux`, `starship`, `kitty`, `cava`, `fastfetch`, `ff-random`) y borra
la copia del repo en `~/.local/share/shell-workflow`. **No** desinstala paquetes del
sistema que haya puesto `tools.sh`.

### Manual

```sh
mv ~/.bashrc.bak ~/.bashrc          # si se reemplazó .bashrc
rm -f ~/.tmux.conf ~/.config/starship.toml ~/.config/cava/config
rm -f ~/.config/kitty/kitty.conf ~/.local/bin/ff-random
rm -rf ~/.config/fastfetch ~/.tmux/plugins/tpm
rm -rf ~/.local/share/shell-workflow
```

Revisa también los backups con timestamp que pueda haber creado `i3dots` en
`~/.local/share/i3dots-state/backups/` si instalaste ambos proyectos.

## Atajos y comandos incluidos

- `update`: detecta la distro (`/etc/os-release`) y actualiza el sistema (Arch, Debian/Ubuntu, Fedora, openSUSE, Alpine, Void).
- `ff` / `fastfetch`: usa el wrapper/randomizer configurado por el proyecto.
- Kitty: tema Catppuccin Mocha con ligera transparencia; splits con `Alt+H` (vertical), `Alt+V` (horizontal) y `Alt+Q` (cerrar split).
- tmux: prefijo `Ctrl+a`, splits `|` / `-`, navegación estilo Vim (`h/j/k/l`) y recarga con `prefix + r`.
- Starship, tmux, cava y fastfetch: configurados con tema Catppuccin Mocha.

## Notas

- Probado en Arch y Debian 12/13. Requiere `bash`; `git` solo para `tools.sh`.
- Los archivos se copian (no se enlazan): puedes editarlos libremente.
- Si instalas también [i3dots](https://github.com/Maurux01/i3dots), omite el
  módulo `kitty` para no sobrescribir la configuración que i3dots enlaza con
  GNU Stow.
- El `.bashrc` comprueba con `command -v` si `starship`, `gh` y `hstr` existen
  antes de cargar sus completions/inits. Con `--skip-tools` no habrá errores
  de `orden no encontrada`, pero tampoco habrá prompt de starship hasta que
  instales el binario (por ejemplo, bajando el release a `~/.local/bin`).
