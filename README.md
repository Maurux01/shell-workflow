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
| `fastfetch/` | `~/.config/fastfetch/config.jsonc` (genera la default con `fastfetch --gen-config` y luego copia la del repo). |
| `utils/` | `~/.config/fastfetch/utils/` + un árbol de symlinks en `~/.config/fastfetch/logos/utils/` para mezclar PNG/GIF/ASCII sin duplicar archivos. |
| `randomizer.sh` | `~/.local/bin/ff-random`. |
| `.bashrc` | Reemplaza `~/.bashrc`; el anterior se guarda en `~/.bashrc.bak`. |

`tools.sh` (opcional) instala desde los repositorios oficiales: fzf, starship,
tmux, fastfetch, yazi (Arch) / lf (Debian), pipes.sh, cmatrix, cbonsai,
figlet, lolcat, chafa, TPM (`~/.tmux/plugins/tpm`), fuentes y completion de
bash. En Debian no instala la fuente Nerd por no estar en `apt`.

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
