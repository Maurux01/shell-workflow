#!/usr/bin/env bash
#
# shell-workflow :: setup.sh
# Bootstrap por curl: instala (clona + ejecuta install.sh) o desinstala.
#
# Uso:
#   curl -fsSL https://raw.githubusercontent.com/Maurux01/shell-workflow/main/setup.sh | bash -s -- install
#   curl -fsSL https://raw.githubusercontent.com/Maurux01/shell-workflow/main/setup.sh | bash -s -- uninstall
#
# Instalar con flags para install.sh (recomendado al usar pipe, porque stdin no es TTY):
#   curl -fsSL https://raw.githubusercontent.com/Maurux01/shell-workflow/main/setup.sh | bash -s -- install -- --no-sudo --skip-tools --yes
#
# Variables:
#   SHELL_WORKFLOW_DIR  Directorio del repo (default: ~/.local/share/shell-workflow)
#   SHELL_WORKFLOW_REF  Rama/tag a usar (default: main)

set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
log_info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $1" >&2; }

REPO_URL="https://github.com/Maurux01/shell-workflow.git"
RAW_BASE="https://raw.githubusercontent.com/Maurux01/shell-workflow/main"
REPO_DIR="${SHELL_WORKFLOW_DIR:-$HOME/.local/share/shell-workflow}"
REF="${SHELL_WORKFLOW_REF:-main}"

usage() {
    cat <<'EOF'
Uso: setup.sh <install|uninstall> [-- opciones]

Comandos:
  install     Clona/actualiza el repo y ejecuta install.sh
  uninstall   Elimina los archivos instalados por shell-workflow

Ejemplos:
  setup.sh install
  setup.sh install -- --no-sudo --skip-tools --yes
  setup.sh uninstall
  setup.sh uninstall -- --yes

Variables de entorno:
  SHELL_WORKFLOW_DIR   Destino del clone (default: ~/.local/share/shell-workflow)
  SHELL_WORKFLOW_REF   Rama/tag (default: main)
EOF
}

need_cmd() {
    command -v "$1" >/dev/null 2>&1 || { log_error "Falta '$1'. Instálalo y reintenta."; exit 1; }
}

confirm() {
    local prompt="$1" ans
    # si se pasó --yes en args globales
    if [[ "${ASSUME_YES:-0}" == "1" ]]; then return 0; fi
    if [[ ! -t 0 ]]; then
        log_error "No hay TTY para confirmar. Vuelve a ejecutar con --yes."
        return 1
    fi
    read -r -p "$prompt [s/N]: " ans || ans=""
    ans="$(printf '%s' "$ans" | tr '[:upper:]' '[:lower:]')"
    [[ "$ans" == "s" || "$ans" == "si" || "$ans" == "sí" || "$ans" == "y" || "$ans" == "yes" ]]
}

do_install() {
    local -a installer_args=("$@")
    need_cmd git
    mkdir -p "$(dirname "$REPO_DIR")"

    if [[ -d "$REPO_DIR/.git" ]]; then
        log_info "Repo existente en $REPO_DIR, actualizando..."
        git -C "$REPO_DIR" fetch --depth 1 origin "$REF" >/dev/null 2>&1 || true
        git -C "$REPO_DIR" checkout "$REF" >/dev/null 2>&1 || true
        git -C "$REPO_DIR" pull --ff-only origin "$REF" 2>/dev/null || log_warn "No se pudo hacer pull (puede haber cambios locales); uso la copia actual."
    else
        log_info "Clonando shell-workflow en $REPO_DIR ..."
        rm -rf "$REPO_DIR"
        git clone --depth 1 --branch "$REF" "$REPO_URL" "$REPO_DIR"
    fi

    chmod +x "$REPO_DIR/install.sh" "$REPO_DIR/tools.sh" "$REPO_DIR/randomizer.sh" "$REPO_DIR/setup.sh" 2>/dev/null || true

    # Si no hay TTY (pipe) y no se pasaron flags, fallar con guía clara.
    if [[ ! -t 0 && ${#installer_args[@]} -eq 0 ]]; then
        log_error "stdin no es un TTY; install.sh no podrá hacer preguntas."
        log_error "Usa flags, por ejemplo:"
        echo "  curl -fsSL ${RAW_BASE}/setup.sh | bash -s -- install -- --no-sudo --skip-tools --yes" >&2
        echo "O instala de forma interactiva:" >&2
        echo "  git clone --depth 1 ${REPO_URL} && cd shell-workflow && ./install.sh" >&2
        exit 1
    fi

    log_info "Ejecutando install.sh ${installer_args[*]:-} ..."
    if [[ -t 0 ]]; then
        bash "$REPO_DIR/install.sh" "${installer_args[@]}"
    else
        # Sin TTY: correr con los flags proporcionados.
        bash "$REPO_DIR/install.sh" "${installer_args[@]}"
    fi
    log_success "Instalación finalizada."
}

do_uninstall() {
    local -a _args=("$@")
    # detectar --yes local
    for a in "${_args[@]}"; do [[ "$a" == "--yes" || "$a" == "-y" ]] && ASSUME_YES=1; done

    log_warn "Esto eliminará la configuración instalada por shell-workflow:"
    echo "  - ~/.tmux.conf"
    echo "  - ~/.config/starship.toml"
    echo "  - ~/.config/kitty/kitty.conf"
    echo "  - ~/.config/cava/config"
    echo "  - ~/.config/fastfetch/ (config y utils/logos del repo)"
    echo "  - ~/.local/bin/ff-random"
    echo "  - ~/.bashrc (se restaurará desde ~/.bashrc.bak si existe)"
    echo "  - $REPO_DIR (copia del repo, si existe)"
    echo ""
    echo "No se desinstalan paquetes del sistema instalados por tools.sh."

    if ! confirm "¿Continuar con la desinstalación?"; then
        log_info "Desinstalación cancelada."
        exit 0
    fi

    # Restaurar .bashrc si hay backup de este repo
    if [[ -f "$HOME/.bashrc.bak" ]]; then
        cp -f "$HOME/.bashrc.bak" "$HOME/.bashrc"
        log_success "Restaurado ~/.bashrc desde ~/.bashrc.bak"
    else
        # Solo borrar si parece el del repo (contiene la marca del workflow)
        if [[ -f "$HOME/.bashrc" ]] && grep -q "shell-workflow" "$HOME/.bashrc" 2>/dev/null; then
            rm -f "$HOME/.bashrc"
            log_warn "~/.bashrc eliminado (no había ~/.bashrc.bak). Crea uno nuevo si lo necesitas."
        else
            log_info "No toco ~/.bashrc (no hay backup y no parece del repo)."
        fi
    fi

    rm -f "$HOME/.tmux.conf"
    rm -f "$HOME/.config/starship.toml"
    rm -f "$HOME/.config/kitty/kitty.conf"
    rm -f "$HOME/.config/cava/config"
    rm -f "$HOME/.local/bin/ff-random"
    rm -rf "$HOME/.config/fastfetch"
    rm -f "$HOME/.config/fastfetch.log" 2>/dev/null || true

    # Limpiar entrada de PATH de .bashrc si quedó algo raro no aplica (ya restauramos)
    # Quitar repo clonado por setup.sh
    if [[ -d "$REPO_DIR" ]]; then
        rm -rf "$REPO_DIR"
        log_success "Eliminado $REPO_DIR"
    fi

    # Si el randomizer también quedó en /usr/local/bin (instalación manual vieja), avisar
    if [[ -f "/usr/local/bin/ff-random" ]]; then
        log_warn "Queda /usr/local/bin/ff-random (instalado a nivel sistema). Elimínalo con: sudo rm -f /usr/local/bin/ff-random"
    fi

    log_success "Desinstalación completada."
}

main() {
    local cmd="${1:-}"
    shift || true

    # separar args del setup y args para el subcomando tras "--"
    local -a cmd_args=()
    local -a passthrough=()
    local saw_sep=0
    for a in "$@"; do
        if [[ "$a" == "--" ]]; then saw_sep=1; continue; fi
        if (( saw_sep )); then passthrough+=("$a"); else cmd_args+=("$a"); fi
    done
    # también aceptar --yes directo
    for a in "${cmd_args[@]}"; do [[ "$a" == "--yes" || "$a" == "-y" ]] && ASSUME_YES=1; done
    export ASSUME_YES="${ASSUME_YES:-0}"

    case "$cmd" in
        install)   do_install "${passthrough[@]}" ;;
        uninstall|remove) do_uninstall "${cmd_args[@]}" ;;
        -h|--help|help|"") usage ;;
        *)
            log_error "Comando desconocido: $cmd"
            usage
            exit 1
            ;;
    esac
}

main "$@"
