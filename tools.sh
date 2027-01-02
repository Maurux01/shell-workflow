#!/bin/bash

# Terminal Utils Installer
# Installs tools from GitHub Stars list + ASCII terminal utilities
# Supports Debian/Ubuntu and Arch Linux

set -u
# NOTA: no usamos `set -e` a propósito: alguna herramienta puede faltar en
# repos y un fallo puntual no debe abortar toda la instalación.
# POLÍTICA: todo se instala SOLO desde repos (apt en Debian, pacman en Arch).
# Nada compilado: sin cargo/rustup, sin make, sin git-clone de herramientas
# (excepción: TPM, que solo existe vía git clone y no compila nada).

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[OK]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Detect OS
detect_os() {
    if [ -f /etc/debian_version ]; then
        OS="debian"
        log_info "Debian/Ubuntu based system detected"
    elif [ -f /etc/arch-release ]; then
        OS="arch"
        log_info "Arch Linux based system detected"
    else
        log_error "Unsupported OS. This script supports Debian and Arch Linux only."
        exit 1
    fi
}

# Update package manager
update_packages() {
    log_info "Updating package manager..."
    if [ "$OS" = "debian" ]; then
        # `apt update` no acepta -y en todas las versiones -> sin flag
        sudo apt update || log_warn "apt update falló, sigo igual."
    elif [ "$OS" = "arch" ]; then
        sudo pacman -Sy --noconfirm || log_warn "pacman -Sy falló, sigo igual."
    fi
}

# Install core tools from the list
install_core_tools() {
    log_info "Installing core terminal utilities..."
    
    if [ "$OS" = "debian" ]; then
        sudo apt install -y \
            git \
            curl \
            fzf \
            starship \
            lf \
            timg \
            tmux \
            mpd \
            playerctl \
            p7zip-full \
            gh \
            hstr \
            cmatrix \
            tty-clock \
            python3-rich \
            figlet \
            lolcat \
            bash-completion \
            chafa \
            ffmpeg \
            bat \
            cava \
            ranger \
        || log_warn "Algún paquete core falló (ver arriba). Sigo con el resto."
        
        log_warn "spotify-player, rmpc y termusic no están en repos Debian, se omiten (sin compilar)."
        
    elif [ "$OS" = "arch" ]; then
        sudo pacman -S --noconfirm \
            git \
            curl \
            fzf \
            starship \
            yazi \
            timg \
            tmux \
            mpd \
            playerctl \
            p7zip \
            github-cli \
            hstr \
            cmatrix \
            tty-clock \
            python-rich \
            figlet \
            lolcat \
            bash-completion \
            chafa \
            ffmpeg \
            bat \
            cava \
            ranger \
        || log_warn "Algún paquete core falló, sigo igual."
    fi
}

# Install ASCII terminal utilities
install_ascii_tools() {
    log_info "Installing ASCII terminal utilities..."
    
    if [ "$OS" = "debian" ]; then
        # OJO: en Debian el paquete se llama pipes-sh (con guion).
        for pkg in cmatrix tty-clock figlet toilet lolcat pipes-sh cbonsai nyancat sl hollywood ninvaders nsnake bastet nudoku asciinema; do
            sudo apt install -y "$pkg" || log_warn "$pkg no disponible/falló, se omite."
        done
        # pueden no estar en todos los repos
        for pkg in asciiquarium; do
            sudo apt install -y "$pkg" 2>/dev/null || log_warn "$pkg no disponible, se omite."
        done
        
    elif [ "$OS" = "arch" ]; then
        for pkg in cmatrix tty-clock figlet toilet lolcat asciiquarium pipes.sh cbonsai nyancat sl hollywood ninvaders nsnake bastet nudoku asciinema; do
            sudo pacman -S --noconfirm "$pkg" || log_warn "$pkg no disponible/falló, se omite."
        done
    fi

    # unimatrix (pipx/pip) - estilo matrix
    if ! command -v unimatrix >/dev/null 2>&1; then
        if command -v pipx >/dev/null 2>&1; then
            pipx install unimatrix || log_warn "unimatrix falló, se omite."
        elif command -v python3 >/dev/null 2>&1; then
            python3 -m pip install --user unimatrix 2>/dev/null || log_warn "unimatrix falló, se omite."
        fi
    else
        log_info "unimatrix already installed"
    fi
}

# Install music players — SOLO desde repos, nada compilado.
# Debian: spotify-player/rmpc/termusic no existen en apt -> se omiten.
# Arch: los tres están en [extra] -> pacman.
install_music_players() {
    if [ "$OS" = "debian" ]; then
        log_warn "spotify-player, rmpc y termusic no están en repos Debian, se omiten (nada compilado)."
        return 0
    elif [ "$OS" = "arch" ]; then
        log_info "Installing music players from repos (pacman)..."
        sudo pacman -S --noconfirm spotify-player rmpc termusic \
            || log_warn "Algún reproductor falló, sigo igual."
    fi
}

# Install kew — SOLO desde repos, nada compilado.
# (kew SÍ está en Debian trixie y en Arch [extra].)
install_kew() {
    if command -v kew &> /dev/null; then
        log_info "kew ya instalado, salto."
        return 0
    fi
    log_info "Installing kew from repos..."
    if [ "$OS" = "debian" ]; then
        sudo apt install -y kew \
            && log_success "kew installed" \
            || log_warn "kew falló, se omite."
    elif [ "$OS" = "arch" ]; then
        sudo pacman -S --noconfirm kew \
            && log_success "kew installed" \
            || log_warn "kew falló, se omite."
    fi
}

# Install Tmux Plugin Manager
# Excepción a la política de repos: TPM solo existe vía git clone.
# No compila nada, solo clona plugins de tmux a ~/.tmux/plugins/tpm.
install_tpm() {
    log_info "Installing Tmux Plugin Manager (TPM)..."

    if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
        git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm" \
            && log_success "TPM installed at ~/.tmux/plugins/tpm" \
            || log_warn "No se pudo clonar TPM, se omite."
    else
        log_info "TPM already installed"
    fi
}

# Install fastfetch if not present
install_fastfetch() {
    if ! command -v fastfetch &> /dev/null; then
        log_info "Installing fastfetch..."
        if [ "$OS" = "debian" ]; then
            sudo apt install -y fastfetch \
                && log_success "fastfetch installed" \
                || log_warn "fastfetch falló, se omite."
        elif [ "$OS" = "arch" ]; then
            sudo pacman -S --noconfirm fastfetch \
                && log_success "fastfetch installed" \
                || log_warn "fastfetch falló, se omite."
        fi
    else
        log_info "fastfetch already installed"
    fi
}

# Install JetBrainsMono — SOLO desde repos, nada compilado ni descargado.
# - Arch: ttf-jetbrains-mono-nerd (parcheada Nerd, con iconos) desde [extra].
# - Debian: solo existe fonts-jetbrains-mono (normal, SIN iconos Nerd).
#   Se instala esa y se avisa: para iconos Nerd completos usar Arch o
#   instalar la Nerd manualmente.
install_nerdfonts() {
    log_info "Checking JetBrainsMono..."

    if fc-list 2>/dev/null | grep -qi "JetBrainsMono"; then
        log_info "JetBrainsMono ya instalada, salto."
        return 0
    fi

    if [ "$OS" = "debian" ]; then
        sudo apt install -y fonts-jetbrains-mono fontconfig \
            || { log_warn "Fuente falló, se omite."; return 0; }
        fc-cache -f >/dev/null 2>&1 || true
        log_warn "En Debian se instaló la JetBrainsMono NORMAL (apt no tiene la Nerd). Los iconos Nerd de starship/tmux pueden faltar."
        log_success "JetBrainsMono (normal) instalada vía apt."
    elif [ "$OS" = "arch" ]; then
        sudo pacman -S --noconfirm ttf-jetbrains-mono-nerd \
            || { log_warn "Fuente falló, se omite."; return 0; }
        fc-cache -f >/dev/null 2>&1 || true
        log_success "JetBrainsMono Nerd instalada vía pacman."
    fi
}

# Setup bash autocomplete
setup_autocomplete() {
    log_info "Setting up bash autocomplete..."
    
    SHELL_RC="$HOME/.bashrc"
    
    # FZF completion and keybindings
    if ! grep -q "fzf completion" "$SHELL_RC" 2>/dev/null; then
        echo "" >> "$SHELL_RC"
        echo "# FZF autocomplete and keybindings" >> "$SHELL_RC"
        echo "[ -f /usr/share/bash-completion/completions/fzf ] && source /usr/share/bash-completion/completions/fzf" >> "$SHELL_RC"
        echo "[ -f /usr/share/fzf/completion.bash ] && source /usr/share/fzf/completion.bash" >> "$SHELL_RC"
        echo "[ -f /usr/share/fzf/key-bindings.bash ] && source /usr/share/fzf/key-bindings.bash" >> "$SHELL_RC"
    fi

    # Starship completion
    if ! grep -q "starship completions bash" "$SHELL_RC" 2>/dev/null; then
        echo "" >> "$SHELL_RC"
        echo "# Starship autocomplete" >> "$SHELL_RC"
        echo "source <(starship completions bash)" >> "$SHELL_RC"
    fi

    # GitHub CLI (gh) completion
    if ! grep -q "gh completion" "$SHELL_RC" 2>/dev/null; then
        echo "" >> "$SHELL_RC"
        echo "# GitHub CLI autocomplete" >> "$SHELL_RC"
        echo "source <(gh completion -s bash)" >> "$SHELL_RC"
    fi

    # HSTR completion
    if ! grep -q "hstr --show-bash-configuration" "$SHELL_RC" 2>/dev/null; then
        echo "" >> "$SHELL_RC"
        echo "# HSTR autocomplete" >> "$SHELL_RC"
        echo "source <(hstr --show-bash-configuration)" >> "$SHELL_RC"
    fi
    
    log_success "Bash autocomplete configured in $SHELL_RC"
}

# Install kitty (terminal por defecto de shell-workflow)
install_kitty() {
    if command -v kitty &> /dev/null; then
        log_info "kitty ya instalado, salto."
        return 0
    fi
    log_info "Installing kitty..."
    if [ "$OS" = "debian" ]; then
        sudo apt install -y kitty \
            && log_success "kitty installed" \
            || log_warn "kitty falló, se omite."
    elif [ "$OS" = "arch" ]; then
        sudo pacman -S --noconfirm kitty \
            && log_success "kitty installed" \
            || log_warn "kitty falló, se omite."
    fi
}

# Terminal Browser (instalador oficial; excepción a política "solo repos")
install_terminal_browser() {
    if command -v terminal-browser >/dev/null 2>&1; then
        log_info "terminal-browser already installed"
        return 0
    fi
    log_info "Installing terminal-browser (official installer)..."
    if curl -fsSL https://terminal-browser.sh/install | bash; then
        log_success "terminal-browser installed"
    else
        log_warn "terminal-browser falló, se omite. Instala manualmente: curl -fsSL https://terminal-browser.sh/install | bash"
    fi
}

# SDKMAN (instalador oficial; excepción a política "solo repos")
install_sdkman() {
    if [ -d "$HOME/.sdkman" ] && [ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]; then
        log_info "SDKMAN already installed"
        return 0
    fi
    log_info "Installing SDKMAN (official installer)..."
    if [ "$OS" = "debian" ]; then
        sudo apt install -y curl zip unzip || log_warn "dependencias de SDKMAN (zip/unzip) fallaron, intento igual."
    elif [ "$OS" = "arch" ]; then
        sudo pacman -S --noconfirm curl zip unzip || log_warn "dependencias de SDKMAN (zip/unzip) fallaron, intento igual."
    fi
    if curl -s "https://get.sdkman.io" | bash; then
        log_success "SDKMAN installed (abre nueva terminal o: source \"$HOME/.sdkman/bin/sdkman-init.sh\")"
    else
        log_warn "SDKMAN falló, se omite."
    fi
}

# spotify-tui (binario release GitHub; upstream archivado; excepción a "solo repos")
install_spotify_tui() {
    if command -v spt >/dev/null 2>&1; then
        log_info "spotify-tui (spt) already installed"
        return 0
    fi
    log_info "Installing spotify-tui (GitHub release binary)..."
    local arch asset url tmp
    arch="$(uname -m)"
    case "$arch" in
        x86_64|amd64) asset="spotify-tui-linux.tar.gz" ;;
        *) log_warn "spotify-tui: arquitectura $arch no soportada por este instalador, se omite."; return 0 ;;
    esac
    url="https://github.com/Rigellute/spotify-tui/releases/latest/download/${asset}"
    tmp="$(mktemp -d)"
    if curl -fsSL "$url" -o "$tmp/spt.tar.gz" && tar -xzf "$tmp/spt.tar.gz" -C "$tmp"; then
        mkdir -p "$HOME/.local/bin"
        if install -m 0755 "$tmp/spt" "$HOME/.local/bin/spt"; then
            log_success "spotify-tui installed to ~/.local/bin/spt"
        else
            log_warn "No se pudo instalar spt en ~/.local/bin"
        fi
    else
        log_warn "spotify-tui falló (descarga/extracción), se omite."
    fi
    rm -rf "$tmp"
}

# Lenguajes de programación
install_dev_languages() {
    log_info "Installing programming languages (java, lua, node, bun, bash, powershell)..."

    # Bash (normalmente ya está instalado)
    if command -v bash >/dev/null 2>&1; then
        log_info "bash already installed"
    else
        if [ "$OS" = "debian" ]; then sudo apt install -y bash || log_warn "bash falló"; 
        elif [ "$OS" = "arch" ]; then sudo pacman -S --noconfirm bash || log_warn "bash falló"; fi
    fi

    # Java (JDK)
    if command -v java >/dev/null 2>&1; then
        log_info "java already installed"
    else
        if [ "$OS" = "debian" ]; then
            sudo apt install -y default-jdk && log_success "Java (default-jdk) installed" || log_warn "Java falló, se omite."
        elif [ "$OS" = "arch" ]; then
            sudo pacman -S --noconfirm jdk-openjdk && log_success "Java (jdk-openjdk) installed" || log_warn "Java falló, se omite."
        fi
    fi

    # Lua
    if command -v lua >/dev/null 2>&1 || command -v lua5.4 >/dev/null 2>&1; then
        log_info "lua already installed"
    else
        if [ "$OS" = "debian" ]; then
            sudo apt install -y lua5.4 && log_success "Lua installed" || log_warn "Lua falló, se omite."
        elif [ "$OS" = "arch" ]; then
            sudo pacman -S --noconfirm lua && log_success "Lua installed" || log_warn "Lua falló, se omite."
        fi
    fi

    # Node.js + npm
    if command -v node >/dev/null 2>&1; then
        log_info "node already installed"
    else
        if [ "$OS" = "debian" ]; then
            sudo apt install -y nodejs npm && log_success "Node.js/npm installed" || log_warn "Node.js/npm falló, se omite."
        elif [ "$OS" = "arch" ]; then
            sudo pacman -S --noconfirm nodejs npm && log_success "Node.js/npm installed" || log_warn "Node.js/npm falló, se omite."
        fi
    fi

    # Bun (instalador oficial; excepción a "solo repos")
    if command -v bun >/dev/null 2>&1 || [ -x "$HOME/.bun/bin/bun" ]; then
        log_info "bun already installed"
    else
        log_info "Installing bun (official installer)..."
        if curl -fsSL https://bun.sh/install | bash; then
            log_success "bun installed (reinicia terminal o source ~/.bashrc)"
        else
            log_warn "bun falló, se omite."
        fi
    fi

    # PowerShell
    if command -v pwsh >/dev/null 2>&1; then
        log_info "PowerShell already installed"
    else
        log_info "Installing PowerShell..."
        if [ "$OS" = "debian" ]; then
            if sudo apt install -y powershell; then
                log_success "PowerShell installed"
            else
                log_warn "PowerShell no está en repos configurados. Intentando configurar repo de Microsoft..."
                sudo apt install -y wget apt-transport-https software-properties-common \
                    && wget -q "https://packages.microsoft.com/config/debian/$(. /etc/os-release && echo $VERSION_ID)/packages-microsoft-prod.deb" -O /tmp/packages-microsoft-prod.deb \
                    && sudo dpkg -i /tmp/packages-microsoft-prod.deb \
                    && rm -f /tmp/packages-microsoft-prod.deb \
                    && sudo apt update \
                    && sudo apt install -y powershell \
                    && log_success "PowerShell installed" \
                    || log_warn "PowerShell falló, se omite."
            fi
        elif [ "$OS" = "arch" ]; then
            # powershell puede estar en repos oficiales o no; intenta pacman
            sudo pacman -S --noconfirm powershell && log_success "PowerShell installed" || log_warn "PowerShell falló (puede requerir AUR), se omite."
        fi
    fi
}

# ytm-player (YouTube Music TUI; se instala con pipx desde PyPI)
install_ytm_player() {
    if command -v ytm >/dev/null 2>&1; then
        log_info "ytm-player already installed"
        return 0
    fi
    log_info "Installing ytm-player (pipx)..."
    if ! command -v pipx >/dev/null 2>&1; then
        if [ "$OS" = "debian" ]; then
            sudo apt install -y pipx || { log_warn "pipx no disponible, se omite ytm-player."; return 0; }
        elif [ "$OS" = "arch" ]; then
            sudo pacman -S --noconfirm python-pipx || { log_warn "pipx no disponible, se omite ytm-player."; return 0; }
        fi
    fi
    if pipx install ytm-player; then
        pipx ensurepath >/dev/null 2>&1 || true
        log_success "ytm-player installed (comando: ytm)"
    else
        log_warn "ytm-player falló, se omite."
    fi
}

# Ranger config (Catppuccin Mocha)
install_ranger_theme() {
    local src_dir
    src_dir="$(dirname "${BASH_SOURCE[0]}")/ranger"
    if [ ! -d "$src_dir" ]; then
        log_warn "No se encontró config de ranger en el repo; se omite tema."
        return 0
    fi
    mkdir -p "$HOME/.config/ranger/colorschemes"
    cp "$src_dir/rc.conf" "$HOME/.config/ranger/rc.conf"
    cp "$src_dir/colorschemes/catppuccin_mocha.py" "$HOME/.config/ranger/colorschemes/catppuccin_mocha.py"
    log_success "Ranger configurado con tema Catppuccin Mocha"
}

# Install cava (visualizador de audio para la terminal)
install_cava() {
    if command -v cava &> /dev/null; then
        log_info "cava ya instalado, salto."
        return 0
    fi
    log_info "Installing cava..."
    if [ "$OS" = "debian" ]; then
        sudo apt install -y cava \
            && log_success "cava installed" \
            || log_warn "cava falló, se omite."
    elif [ "$OS" = "arch" ]; then
        sudo pacman -S --noconfirm cava \
            && log_success "cava installed" \
            || log_warn "cava falló, se omite."
    fi
}

# Full-stack terminal tools (APIs, DB, Docker, etc.)
install_fullstack_tools() {
    log_info "Installing full-stack terminal tools..."

    # Paquetes por repo (nombres pueden variar por distro)
    if [ "$OS" = "debian" ]; then
        for pkg in httpie xh jq yq glow pgcli mycli litecli curlie grpcurl bandwhich lazygit; do
            sudo apt install -y "$pkg" || log_warn "$pkg no disponible/falló, se omite."
        done
        # bottom/lazydocker/k9s/dive/atac no siempre en apt
    elif [ "$OS" = "arch" ]; then
        for pkg in httpie xh jq go-yq glow pgcli mycli litecli grpcurl lazydocker k9s dive bottom bandwhich curlie lazygit; do
            sudo pacman -S --noconfirm "$pkg" || log_warn "$pkg no disponible/falló, se omite."
        done
    fi

    # Herramientas Python vía pipx (posting, harlequin)
    if ! command -v pipx >/dev/null 2>&1; then
        if [ "$OS" = "debian" ]; then sudo apt install -y pipx || true; fi
        if [ "$OS" = "arch" ]; then sudo pacman -S --noconfirm python-pipx || true; fi
    fi
    if command -v pipx >/dev/null 2>&1; then
        command -v posting >/dev/null 2>&1 || pipx install posting || log_warn "posting falló, se omite."
        command -v harlequin >/dev/null 2>&1 || pipx install harlequin || log_warn "harlequin falló, se omite."
    else
        log_warn "pipx no disponible; se omiten posting/harlequin."
    fi

    # fx (JSON viewer) vía npm si existe
    if command -v fx >/dev/null 2>&1; then
        log_info "fx already installed"
    elif command -v npm >/dev/null 2>&1; then
        sudo npm install -g fx 2>/dev/null || npm install -g fx 2>/dev/null || log_warn "fx falló, se omite."
    else
        log_warn "npm no disponible; se omite fx."
    fi


    # lazydocker
    if ! command -v lazydocker >/dev/null 2>&1; then
        log_info "Installing lazydocker..."
        curl -fsSL https://raw.githubusercontent.com/jesseduffield/lazydocker/master/scripts/install_update_linux.sh | bash 2>/dev/null \
            && log_success "lazydocker installed" || log_warn "lazydocker falló, se omite."
    else
        log_info "lazydocker already installed"
    fi

    # k9s
    if ! command -v k9s >/dev/null 2>&1; then
        log_info "Installing k9s..."
        local tmp; tmp="$(mktemp -d)"
        local arch; arch="$(uname -m)"; case "$arch" in x86_64) arch=amd64 ;; aarch64) arch=arm64 ;; esac
        local url="https://github.com/derailed/k9s/releases/latest/download/k9s_Linux_${arch}.tar.gz"
        if curl -fsSL "$url" -o "$tmp/k9s.tar.gz" && tar -xzf "$tmp/k9s.tar.gz" -C "$tmp" k9s; then
            sudo install -m 0755 "$tmp/k9s" /usr/local/bin/k9s && log_success "k9s installed" || { mkdir -p "$HOME/.local/bin" && install -m 0755 "$tmp/k9s" "$HOME/.local/bin/k9s" && log_success "k9s installed to ~/.local/bin"; }
        else
            log_warn "k9s falló, se omite."
        fi
        rm -rf "$tmp"
    else
        log_info "k9s already installed"
    fi

    # dive
    if ! command -v dive >/dev/null 2>&1; then
        log_info "Installing dive..."
        local tmp; tmp="$(mktemp -d)"
        local arch; arch="$(uname -m)"; case "$arch" in x86_64) arch=amd64 ;; aarch64) arch=arm64 ;; esac
        local ver; ver="$(curl -fsSL https://api.github.com/repos/wagoodman/dive/releases/latest | grep -Po '"tag_name":\s*"v\K[^"]+' | head -1)"
        if [ -n "$ver" ] && curl -fsSL "https://github.com/wagoodman/dive/releases/download/v${ver}/dive_${ver}_linux_${arch}.tar.gz" -o "$tmp/dive.tar.gz" \
            && tar -xzf "$tmp/dive.tar.gz" -C "$tmp" dive; then
            sudo install -m 0755 "$tmp/dive" /usr/local/bin/dive && log_success "dive installed" || { mkdir -p "$HOME/.local/bin" && install -m 0755 "$tmp/dive" "$HOME/.local/bin/dive" && log_success "dive installed to ~/.local/bin"; }
        else
            log_warn "dive falló, se omite."
        fi
        rm -rf "$tmp"
    else
        log_info "dive already installed"
    fi

    # atac (TUI API client)
    if ! command -v atac >/dev/null 2>&1; then
        log_info "Installing atac..."
        local tmp; tmp="$(mktemp -d)"
        local arch; arch="$(uname -m)"; case "$arch" in x86_64) arch=x86_64 ;; aarch64) arch=aarch64 ;; esac
        local ver; ver="$(curl -fsSL https://api.github.com/repos/Julien-cpsn/ATAC/releases/latest | grep -Po '"tag_name":\s*"v\K[^"]+' | head -1)"
        if [ -n "$ver" ] && curl -fsSL "https://github.com/Julien-cpsn/ATAC/releases/download/v${ver}/atac-v${ver}-${arch}-unknown-linux-gnu.tar.gz" -o "$tmp/atac.tar.gz" \
            && tar -xzf "$tmp/atac.tar.gz" -C "$tmp"; then
            local bin; bin="$(find "$tmp" -type f -name 'atac' | head -1)"
            if [ -n "$bin" ]; then
                sudo install -m 0755 "$bin" /usr/local/bin/atac && log_success "atac installed" || { mkdir -p "$HOME/.local/bin" && install -m 0755 "$bin" "$HOME/.local/bin/atac" && log_success "atac installed to ~/.local/bin"; }
            else
                log_warn "atac: binario no encontrado en el paquete."
            fi
        else
            log_warn "atac falló, se omite."
        fi
        rm -rf "$tmp"
    else
        log_info "atac already installed"
    fi

    # lazysql (TUI SQL client)
    if ! command -v lazysql >/dev/null 2>&1; then
        log_info "Installing lazysql..."
        local tmp; tmp="$(mktemp -d)"
        local arch; arch="$(uname -m)"; case "$arch" in x86_64) arch=x86_64 ;; aarch64) arch=arm64 ;; esac
        local ver; ver="$(curl -fsSL https://api.github.com/repos/jorgerojas26/lazysql/releases/latest | grep -Po '"tag_name":\s*"v?\K[^"]+' | head -1)"
        if [ -n "$ver" ] && curl -fsSL "https://github.com/jorgerojas26/lazysql/releases/download/v${ver}/lazysql_Linux_${arch}.tar.gz" -o "$tmp/lazysql.tar.gz" \
            && tar -xzf "$tmp/lazysql.tar.gz" -C "$tmp" lazysql; then
            sudo install -m 0755 "$tmp/lazysql" /usr/local/bin/lazysql && log_success "lazysql installed" || { mkdir -p "$HOME/.local/bin" && install -m 0755 "$tmp/lazysql" "$HOME/.local/bin/lazysql" && log_success "lazysql installed to ~/.local/bin"; }
        else
            log_warn "lazysql falló, se omite."
        fi
        rm -rf "$tmp"
    else
        log_info "lazysql already installed"
    fi
}

# Apps de escritorio (API/DB/comunicación)
install_desktop_apps() {
    log_info "Installing desktop apps (Insomnia, Discord, DBeaver)..."

    # DBeaver CE
    if command -v dbeaver >/dev/null 2>&1; then
        log_info "DBeaver already installed"
    else
        if [ "$OS" = "debian" ]; then
            sudo apt install -y dbeaver-ce && log_success "DBeaver installed" || log_warn "DBeaver falló, se omite."
        elif [ "$OS" = "arch" ]; then
            sudo pacman -S --noconfirm dbeaver || log_warn "DBeaver falló, se omite."
        fi
    fi

    # Discord
    if command -v discord >/dev/null 2>&1; then
        log_info "Discord already installed"
    else
        if [ "$OS" = "debian" ]; then
            local tmp; tmp="$(mktemp -d)"
            if curl -fL "https://discord.com/api/download?platform=linux&format=deb" -o "$tmp/discord.deb"; then
                sudo apt install -y "$tmp/discord.deb" && log_success "Discord installed" || log_warn "Discord falló, se omite."
            else
                log_warn "Discord download falló, se omite."
            fi
            rm -rf "$tmp"
        elif [ "$OS" = "arch" ]; then
            sudo pacman -S --noconfirm discord && log_success "Discord installed" || log_warn "Discord falló, se omite."
        fi
    fi

    # Insomnia
    if command -v insomnia >/dev/null 2>&1; then
        log_info "Insomnia already installed"
    else
        if [ "$OS" = "debian" ]; then
            local tmp; tmp="$(mktemp -d)"
            if curl -fL "https://github.com/Kong/insomnia/releases/latest/download/Insomnia.Core-amd64.deb" -o "$tmp/insomnia.deb"; then
                sudo apt install -y "$tmp/insomnia.deb" && log_success "Insomnia installed" || log_warn "Insomnia falló, se omite."
            else
                log_warn "Insomnia download falló, se omite."
            fi
            rm -rf "$tmp"
        elif [ "$OS" = "arch" ]; then
            sudo pacman -S --noconfirm insomnia && log_success "Insomnia installed" || log_warn "Insomnia falló (puede requerir AUR), se omite."
        fi
    fi
}

# Install Xournal++ (PDF viewer/annotator)
install_xournalpp() {
    if command -v xournalpp >/dev/null 2>&1; then
        log_info "Xournal++ already installed"
        return 0
    fi
    log_info "Installing Xournal++..."
    if [ "$OS" = "debian" ]; then
        sudo apt install -y xournalpp \
            && log_success "Xournal++ installed" \
            || log_warn "Xournal++ falló, se omite."
    elif [ "$OS" = "arch" ]; then
        sudo pacman -S --noconfirm xournalpp \
            && log_success "Xournal++ installed" \
            || log_warn "Xournal++ falló, se omite."
    fi
}

# Install OBS Studio
install_obs() {
    if command -v obs >/dev/null 2>&1; then
        log_info "OBS Studio already installed"
        return 0
    fi
    log_info "Installing OBS Studio..."
    if [ "$OS" = "debian" ]; then
        sudo apt install -y obs-studio \
            && log_success "OBS Studio installed" \
            || log_warn "OBS Studio falló, se omite."
    elif [ "$OS" = "arch" ]; then
        sudo pacman -S --noconfirm obs-studio \
            && log_success "OBS Studio installed" \
            || log_warn "OBS Studio falló, se omite."
    fi
}

# Install chafa (imagen -> texto: logos png/gif de fastfetch en cualquier terminal)
install_chafa() {
    if command -v chafa &> /dev/null; then
        log_info "chafa ya instalado, salto."
        return 0
    fi
    log_info "Installing chafa..."
    if [ "$OS" = "debian" ]; then
        sudo apt install -y chafa \
            && log_success "chafa installed" \
            || log_warn "chafa falló, se omite."
    elif [ "$OS" = "arch" ]; then
        sudo pacman -S --noconfirm chafa \
            && log_success "chafa installed" \
            || log_warn "chafa falló, se omite."
    fi
}

# Set kitty como terminal por defecto del sistema (x-terminal-emulator).
# El `export TERMINAL="kitty"` va en el .bashrc del repo (install.sh lo copia).
set_default_terminal() {
    if ! command -v kitty &> /dev/null; then
        log_warn "kitty no instalado, no puedo ponerlo por defecto."
        return 0
    fi
    if command -v update-alternatives &> /dev/null; then
        sudo update-alternatives --install /usr/bin/x-terminal-emulator x-terminal-emulator /usr/bin/kitty 50 >/dev/null 2>&1 || true
        if sudo update-alternatives --set x-terminal-emulator /usr/bin/kitty >/dev/null 2>&1; then
            log_success "kitty como x-terminal-emulator por defecto"
        else
            log_warn "No se pudo fijar x-terminal-emulator (¿sin sudo?)."
        fi
    else
        log_warn "Sin update-alternatives, solo queda export TERMINAL=kitty."
    fi
}

# Setup starship prompt
setup_starship() {
    log_info "Setting up starship prompt..."
    
    SHELL_RC="$HOME/.bashrc"
    
    if [ -n "$SHELL_RC" ]; then
        if ! grep -q "starship init" "$SHELL_RC"; then
            echo "" >> "$SHELL_RC"
            echo "# Starship prompt" >> "$SHELL_RC"
            echo "eval \"\$(starship init bash)\"" >> "$SHELL_RC"
            log_success "Starship added to $SHELL_RC"
        else
            log_info "Starship already configured in $SHELL_RC"
        fi
    fi
}

# Pide la clave sudo UNA sola vez al inicio y mantiene la sesión viva
# mientras corre el instalador (si no, cada `sudo apt/pacman ...` la repide).
ensure_sudo() {
    command -v sudo >/dev/null 2>&1 || return 0
    if (( EUID == 0 )); then return 0; fi
    log_info "Se necesita sudo para instalar paquetes (una sola vez)..."
    sudo -v || { log_error "Sin sudo no se puede continuar."; exit 1; }
    ( while kill -0 $$ 2>/dev/null; do sudo -n true 2>/dev/null; sleep 45; done ) &
    SUDO_ALIVE_PID=$!
    trap 'kill "$SUDO_ALIVE_PID" 2>/dev/null || true' EXIT
}

# Main installation flow
main() {
    ensure_sudo
    echo "========================================"
    echo "  Terminal Utils Installer"
    echo "========================================"
    echo ""
    
    detect_os
    update_packages
    install_core_tools
    install_ascii_tools
    install_music_players
    install_kew
    install_tpm
    install_fastfetch
    install_nerdfonts
    install_kitty
    install_cava
    install_terminal_browser
    install_sdkman
    install_dev_languages
    install_fullstack_tools
    install_desktop_apps
    install_spotify_tui
    install_ytm_player
    install_xournalpp
    install_obs
    install_ranger_theme
    install_chafa
    set_default_terminal
    setup_autocomplete
    setup_starship
    
    echo ""
    echo "========================================"
    echo "  Installation Complete"
    echo "========================================"
    echo ""
    echo "Installed tools (solo repos, nada compilado):"
    echo "  Core: fzf, starship, timg, tmux, mpd, playerctl, 7zip, gh, hstr"
    echo "  ASCII/fun: cmatrix, tty-clock, pipes.sh, cbonsai, figlet, lolcat, nyancat, sl, hollywood, unimatrix, asciiquarium, nsnake, ninvaders, bastet, nudoku, asciinema"
    echo "  Música: spotify-player, rmpc, termusic (solo Arch, en Debian se omiten)"
    echo "  Música extra: spotify-tui (binario release), ytm-player (pipx/PyPI)"
    echo "  File manager: yazi (Arch, desde repo) / lf (Debian, desde repo)"
    echo "  Reproductor C: kew (desde repo)"
    echo "  Terminal: kitty (por defecto, TERMINAL=kitty), cava, chafa, terminal-browser"
    echo "  Media: OBS Studio, Xournal++ (PDF)"
    echo "  Apps: Insomnia, Discord, DBeaver"
    echo "  Dev: SDKMAN! (instalador oficial)"
    echo "  Lenguajes: Java, Lua, Node.js/npm, Bun, Bash, PowerShell"
    echo "  Full-stack: posting, atac, xh/httpie, harlequin, pgcli/mycli/litecli, lazydocker, k9s, dive, fx, yq, grpcurl, glow, lazygit, lazysql, etc."
    echo "  Other: TPM (git clone, sin compilar), fastfetch, bash-completion, JetBrainsMono (Nerd en Arch / normal en Debian)"
    echo ""
    echo "Next steps:"
    echo "  1. Restart your terminal or run: source ~/.bashrc"
    echo "  2. For tmux plugins, press Ctrl+b then I inside tmux"
    echo ""
}

# Run main function
main "$@"
