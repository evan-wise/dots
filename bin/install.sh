#!/usr/bin/env bash
# Author: Evan Wise
# Purpose: Installs system packages

set -o errexit
set -o nounset

# Functions
################################################################################

echoerr() {
    echo "$@" 1>&2
}

# Main Body
################################################################################

while [ $# -gt 0 ]; do
    case "$1" in
        -h|--help)
            echo "Usage: $0"
            exit 0
            ;;
        *)
            echoerr "Unknown option: $1"
            exit 1
            ;;
    esac
    shift
done

echo "Creating directories..."
mkdir -p "$HOME/src"

if command -v pacman &> /dev/null; then
  # If installing in arch, this is a dev laptop
  # Install base-devel, git and rust to bootstrap paru
  if ! command -v paru &> /dev/null; then
    echo "Bootstrapping paru..."
    sudo pacman -Sy --noconfirm base-devel git rustup
    rustup default stable
    pushd "$HOME/src"
    git clone https://aur.archlinux.org/paru.git
    pushd paru
    makepkg -si
    popd
    popd
  fi
  # Includes UI packages as well since this is a laptop...
  echo "Installing packages..."
  paru -Sy --noconfirm ufw btrfs-progs base-devel rsync git docker docker-compose tmux neovim tree-sitter-cli luarocks mise gcc rustup pyright ripgrep dnsutils viu ttf-fira-code ttf-firacode-nerd ttf-nerd-fonts-symbols ttf-nerd-fonts-symbols-mono nerdfix ttf-font-awesome noto-fonts noto-fonts-cjk noto-fonts-emoji ttf-dejavu ttf-liberation ttf-ms-fonts lua-language-server jq greetd hyprland-git hyprpolkitagent-git xdg-desktop-portal-hyprland-git mesa hyprlock-git hypridle-git hyprlauncher-git hyprpicker-git qt5-wayland qt6-wayland brightnessctl waybar dunst gnome-keyring libsecret libappindicator kvantum qt6ct qt5ct nwg-look gruvbox-gtk-theme-git kvantum-theme-gruvbox-git gruvbox-plus-icon-theme-git pipewire pipewire-pulse pipewire-alsa pipewire-jack wireplumber pavucontrol bluez bluez-utils blueman udisks2 udiskie pcsclite ccid ntfs-3g exfatprogs wezterm-git thunar tumbler ffmpegthumbnailer poppler-glib libgsf vivaldi flameshot grim slurp yubico-authenticator keepassxc dropbox obsidian discord zoom signal-desktop appflowy-bin libreoffice-fresh vlc qimgv-git wl-clipboard tlp tlp-rdw pandoc-cli
  echo "Installing Node.js LTS and the dev container CLI..."
  # The CLI is its own mise tool so that it survives Node upgrades.
  mise use -g node@lts devcontainer-cli@latest
  echo "Installing Android cross-targets for rust..."
  rustup target add aarch64-linux-android armv7-linux-androideabi i686-linux-android x86_64-linux-android
  echo "Installing dioxus cli..."
  cargo install dioxus-cli
  echo "Installing Android build tools..."
  paru -S --noconfirm android-tools android-udev android-studio jdk17-openjdk qemu-base
  # The udev rules also tag devices uaccess, but the group covers sessions
  # without a local seat (ssh, services, containers).
  sudo usermod -aG adbusers "$USER"
  echo "Setting up timesyncd..."
  sudo systemctl enable --now systemd-timesyncd
  echo "Setting up ufw..."
  sudo ufw default deny incoming
  sudo ufw default allow outgoing
  sudo ufw enable
  sudo systemctl enable --now ufw
  echo "Setting up greetd..."
  sudo cp ~/.config/greetd/config.toml /etc/greetd/config.toml 
  sudo chown root:root /etc/greetd/config.toml
  sudo chmod 644 /etc/greetd/config.toml
  sudo systemctl enable greetd.service
  echo "Setting up docker..."
  sudo systemctl enable --now docker.socket
  sudo usermod -aG docker "$USER"
  echo "Setting up pcscd (smart cards)..."
  sudo systemctl enable --now pcscd
  sudo usermod -aG pcscd "$USER"
  echo "Setting up USB automounting..."
  sudo systemctl enable --now udisks2.service
  systemctl --user enable --now udiskie
  echo "Setting up Bluetooth..."
  sudo systemctl enable --now bluetooth.service
  systemctl --user enable --now blueman-applet
  echo "Setting up NetworkManager..."
  sudo systemctl enable --now NetworkManager.service
  sudo systemctl enable --now NetworkManager-dispatcher.service
  echo "Setting up TLP (power consumption)..."
  sudo mkdir -p /etc/tlp.d
  sudo cp ~/.config/tlp/99-custom.conf /etc/tlp.d/99-custom.conf
  sudo chown root:root /etc/tlp.d/99-custom.conf
  sudo chmod 644 /etc/tlp.d/99-custom.conf
  sudo systemctl enable --now tlp.service
  echo "Setting up power-consumption brightness control scripts..."
  sudo cp ~/.config/power-brightness/power-brightness.sh /usr/local/bin/power-brightness.sh
  sudo chown root:root /usr/local/bin/power-brightness.sh
  sudo chmod 755 /usr/local/bin/power-brightness.sh
  sudo cp ~/.config/power-brightness/99-power-brightness.rules /etc/udev/rules.d/99-power-brightness.rules
  sudo chown root:root /etc/udev/rules.d/99-power-brightness.rules
  sudo chmod 644 /etc/udev/rules.d/99-power-brightness.rules
  sudo cp ~/.config/power-brightness/power-brightness.service /etc/systemd/system/power-brightness.service
  sudo chown root:root /etc/systemd/system/power-brightness.service
  sudo chmod 644 /etc/systemd/system/power-brightness.service
  sudo systemctl daemon-reload
  sudo udevadm control --reload-rules
  echo "Building shades (shader wallpaper)..."
  "$HOME"/bin/build-shades.sh
  echo "Setting up PipeWire..."
  systemctl --user enable --now pipewire pipewire-pulse wireplumber
  echo "Setting up hyprpolkitagent..."
  systemctl --user enable --now hyprpolkitagent
  echo ""
  echo "Theme setup — run these GUI tools to finish:"
  echo "  kvantummanager  — select Gruvbox theme, click Apply"
  echo "  qt6ct           — set Style to 'kvantum', apply"
  echo "  qt5ct           — set Style to 'kvantum', apply"
  echo "  nwg-look        — select Gruvbox GTK theme + Gruvbox Plus icon theme, apply"
  echo ""
elif command -v apt &> /dev/null; then
  # If installing in Debian or Ubuntu this is a server or WSL VM
  echo "Installing packages..."
  sudo apt install -y build-essential git tmux neovim gcc rustup pyright ripgrep
  if ! command -v brew &> /dev/null; then
    echoerr "Please install brew manually."
    exit 1
  fi
  echo "Installing brew packages..."
  brew install mise lua-language-server
  echo "Installing Node.js LTS and the dev container CLI..."
  mise use -g node@lts devcontainer-cli@latest
elif command -v brew &> /dev/null; then
  # If brew is present but not apt this is probably a Mac device...
  echo "Installing brew taps..."
  brew tap xo/xo
  echo "Installing brew formulae..."
  brew install tmux neovim ripgrep tree-sitter-cli luarocks usql dos2unix mise lua-language-server pyright
  echo "Installing Node.js LTS, Rust stable and the dev container CLI..."
  mise use -g node@lts rust@stable devcontainer-cli@latest
else
  echoerr "Unsupported package manager."
  exit 1
fi

echo "Installing language servers and formatters..."
mise use -g biome@latest npm:typescript@latest \
  npm:@astrojs/language-server@latest

if [ ! -d "$HOME"/.tmux/plugins/tpm ]; then
  echo "Cloning tpm..."
  git clone https://github.com/tmux-plugins/tpm "$HOME"/.tmux/plugins/tpm
fi
