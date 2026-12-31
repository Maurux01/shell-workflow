#!/usr/bin/env bash
# kalitools.sh - Instala herramientas útiles de terminal para análisis/monitoreo (Kali/Debian/Ubuntu)
# Uso: sudo ./kalitools.sh

set -u

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info()  { echo -e "${BLUE}[INFO]${NC} $1"; }
log_ok()    { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  log_error "Ejecuta este script como root: sudo $0"
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

# Evita prompt interactivo de wireshark/tshark (captura no-root)
if command -v debconf-set-selections >/dev/null 2>&1; then
  echo "wireshark-common wireshark-common/install-setuid boolean false" | debconf-set-selections || true
fi

log_info "Actualizando índices de paquetes..."
apt update

PACKAGES=(
  # Logs / análisis
  lnav
  jq
  goaccess
  csvkit

  # Red / captura
  tshark
  zeek
  suricata
  ngrep
  tcpdump
  nmap
  masscan
  net-tools
  curl
  wget
  iftop
  nethogs

  # Auditoría / hardening
  auditd
  lynis
  rkhunter
  chkrootkit

  # Utilidades CLI modernas
  ripgrep
  fd-find
  eza
  zoxide
  bat
  git-delta

  # Monitoreo / sistema
  btop
  nvtop
  htop
  iotop
  lazygit

  # Dev / base
  git
  python3
  python3-pip
  python3-venv
)

log_info "Instalando paquetes..."
FAILED=()
for pkg in "${PACKAGES[@]}"; do
  if apt install -y --no-install-recommends "$pkg"; then
    log_ok "$pkg"
  else
    log_warn "No se pudo instalar: $pkg"
    FAILED+=("$pkg")
  fi
done

# Sugerencias de symlinks (Debian/Kali suelen usar batcat/fdfind)
if command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1; then
  log_info "Nota: en Debian/Kali 'bat' se instala como 'batcat'. Puedes crear alias: alias bat='batcat'"
fi
if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
  log_info "Nota: en Debian/Kali 'fd-find' se instala como 'fdfind'. Puedes crear alias: alias fd='fdfind'"
fi

echo
log_info "Instalación finalizada."
if [ ${#FAILED[@]} -gt 0 ]; then
  log_warn "Paquetes con error (${#FAILED[@]}): ${FAILED[*]}"
  log_warn "Algunos pueden no estar disponibles en tu versión de distro/repos."
  exit 1
fi

log_ok "Todos los paquetes se instalaron correctamente."
