#!/usr/bin/env bash

username="${SUDO_USER:-$USER}"
home="$(getent passwd "$username" | cut -d: -f6)"

mkdir -p "$home/.local/share" "$home/.config"
sudo chown -R "$username:" "$home/.local" "$home/.config"

if [[ -z "$home" ]]; then
    echo "Home directory not found!"
    exit 1
fi

echo "Installation script for daily programs by zcharka"

# update
sudo pacman -Syu --noconfirm

#repos
echo "Adding the repos"
# linexin-repo
sudo pacman-key --recv-keys D983B0DF839B8A5E5699BA3499455E14A4CD88E6 --keyserver keyserver.ubuntu.com
sudo pacman-key --lsign-key D983B0DF839B8A5E5699BA3499455E14A4CD88E6

if ! grep -Fxq '[linexin-repo]' /etc/pacman.conf; then
    sudo tee -a /etc/pacman.conf > /dev/null <<'EOF'
[linexin-repo]
SigLevel = Optional DatabaseOptional TrustedOnly
Server = https://petexy.github.io/linexin-repo/x86_64
EOF
fi

sudo pacman -Sy linexin-keyring --noconfirm

# cachyos
sudo pacman-key --recv-keys F3B607488DB35A47 --keyserver keyserver.ubuntu.com
sudo pacman-key --lsign-key F3B607488DB35A47

sudo pacman -U 'https://mirror.cachyos.org/repo/x86_64/cachyos/cachyos-keyring-20240331-1-any.pkg.tar.zst' \
'https://mirror.cachyos.org/repo/x86_64/cachyos/cachyos-mirrorlist-27-1-any.pkg.tar.zst' \
'https://mirror.cachyos.org/repo/x86_64/cachyos/cachyos-v3-mirrorlist-27-1-any.pkg.tar.zst' \
'https://mirror.cachyos.org/repo/x86_64/cachyos/cachyos-v4-mirrorlist-27-1-any.pkg.tar.zst' \
'https://mirror.cachyos.org/repo/x86_64/cachyos/pacman-7.1.0.r9.g54d9411-6-x86_64.pkg.tar.zst' --noconfirm

if ! grep -Fxq '[cachyos]' /etc/pacman.conf; then
    sudo tee -a /etc/pacman.conf > /dev/null <<'EOF'
[cachyos]
Include = /etc/pacman.d/cachyos-mirrorlist
EOF
fi

sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf

sudo pacman -Sy

echo "Installing programs"
# installation
sudo pacman -S librewolf steam discord python protontricks wine filezilla flatpak git base-devel tailscale vlc prismlauncher btop libreoffice firefox gimp dnsmasq cmake extra-cmake-modules fastfetch curl unzip glib2 linexin-center discover kate firefox fakeroot vulkan-headers --noconfirm
sudo pacman -S fakeroot --noconfirm
# AUR (wrappers and programs)
sudo rm -rf /tmp/yay /tmp/kwin /tmp/layan /tmp/tela
git clone https://aur.archlinux.org/yay.git /tmp/yay
cd /tmp/yay
makepkg -si --noconfirm

yay -S pamac-aur anydesk-bin antigravity hydra-launcher-bin protonup-qt --noconfirm

# flatpak
sudo flatpak remote-add --if-not-exists --system flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install flathub --system io.github.Faugus.faugus-launcher it.mijorus.gearlever org.vinegarhq.Sober -y

# virtualisation
sudo pacman -S --needed --noconfirm libvirt virt-manager
sudo systemctl enable --now libvirtd 
sudo usermod -aG libvirt "$USER"
sudo virsh -c qemu:///system net-autostart default && sudo virsh -c qemu:///system net-start default

# cups
sudo pacman -S --needed --noconfirm cups cups-filters system-config-printer
sudo systemctl enable --now cups.service

# Installing bibata modern classic
if [ ! -d "/usr/share/icons/Bibata-Modern-Classic" ]; then
    curl -sL "https://github.com/ful1e5/Bibata_Cursor/releases/latest/download/Bibata-Modern-Classic.tar.xz" -o /tmp/bibata.tar.xz
    sudo tar -xf /tmp/bibata.tar.xz -C /usr/share/icons/
    rm -f /tmp/bibata.tar.xz
fi

# custom fastfetch
mkdir $home/.config/fastfetch
cat <<'EOF' > $home/.config/fastfetch/config.jsonc
{

  "display": {
    "key": {
      "width": 15,
    },
    "color": "#cbd5e1",
    "separator": "~>",
  },
  "modules": [
    "break",
    {
      "type": "title",
      "format": "{6}",
      "color": "#e11d48",
    },
    "separator",
    {
      "type": "os",
      "key": "OS       ",
      "keyColor": "#4fd1c5",
      "format": "Arch (btw) Linux",
    },
    {
      "type": "kernel",
      "key": "Kernel   ",
      "keyColor": "#4fd1c5",
      "format": "{1} {2}",
    },
    {
      "type": "users",
      "key": "User     ",
      "keyColor": "#4fd1c5",
      "format": "Sebastian",
    },
    "break",
    {
      "type": "uptime",
      "key": "Uptime   ",
      "keyColor": "#4fd1c5",
    },
    {
      "type": "board",
      "key": "Device   ",
      "keyColor": "#4fd1c5",
      "format": "Dell G15 5530",
    },
    {
      "type": "bios",
      "key": "Bios     ",
      "keyColor": "#4fd1c5",
      "format": "{4}",
    },
    {
      "type": "cpu",
      "key": "CPU      ",
      "temp": true,
      "showPeCoreCount": true,
      "keyColor": "#4fd1c5",
      "format": "{1}",
    },
    {
      "type": "gpu",
      "key": "GPU      ",
      "temp": true,
      "showPeCoreCount": true,
      "keyColor": "#4fd1c5",
      "format": "{1} {2} {4}",
    },
    {
      "type": "memory",
      "key": "RAM      ",
      "temp": true,
      "showPeCoreCount": true,
      "keyColor": "#4fd1c5",
      "format": "{1} / {2} {3}",
    },
    "break",
    {
      "type": "Disk",
      "key": "Disk     ",
      "keyColor": "#4fd1c5",
      "format": "{1} / {2} {3} ",
    },
  ],
}

EOF

echo "Choosing and installing DE"


install_gnome_extension() {
    local UUID="$1"
    local DEST="/usr/share/gnome-shell/extensions/${UUID}"

    if [ -d "$DEST" ]; then
        echo "Extension $UUID already installed, skipping."
        return 0
    fi

    echo "Installing GNOME extension: $UUID ..."

    local INFO=""
    local DOWNLOAD_URL=""
    local SHELL_VERSION
    for SHELL_VERSION in "51" "50"; do
        INFO=$(curl -s "https://extensions.gnome.org/extension-info/?uuid=${UUID}&shell_version=${SHELL_VERSION}" 2>/dev/null)
        DOWNLOAD_URL=$(echo "$INFO" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('download_url',''))" 2>/dev/null)
        if [ -n "$DOWNLOAD_URL" ]; then
            break
        fi
    done

    if [ -z "$DOWNLOAD_URL" ]; then
        echo "WARNING: Could not find download URL for $UUID, skipping."
        return 1
    fi

    sudo mkdir -p "$DEST"
    curl -sL "https://extensions.gnome.org${DOWNLOAD_URL}" -o /tmp/ext.zip
    sudo unzip -qo /tmp/ext.zip -d "$DEST"
    rm -f /tmp/ext.zip
    sudo chmod -R 755 "$DEST"

    if [ -d "${DEST}/schemas" ]; then
        sudo glib-compile-schemas "${DEST}/schemas" || true
    fi

    echo "Installed $UUID successfully."

}

install_plasma() {
    echo "Instalowanie KDE Plasma"
    sudo pacman -S plasma-desktop kwin kvantum kinexin-deco linexin-desktop-presets --noconfirm
    yay -S qt5-tools --noconfirm
    mkdir -p /tmp/kwin/glass && mkdir -p /tmp/kwin/corners
    git clone https://github.com/4v3ngR/kwin-effects-glass /tmp/kwin/glass
    cd /tmp/kwin/glass
    mkdir build
    cd build
    cmake .. -DCMAKE_INSTALL_PREFIX=/usr
    make -j$(nproc)
    sudo make install
    # rounded corners
    git clone https://github.com/matinlotfali/KDE-Rounded-Corners /tmp/kwin/corners
    cd /tmp/kwin/corners
    mkdir build
    cd build
    cmake ..
    cmake --build . -j
    sudo make install
    # theme
    git clone https://github.com/vinceliuice/layan-kde /tmp/layan
    cd /tmp/layan
    ./install.sh
    # icons
    mkdir /tmp/tela
    git clone https://github.com/vinceliuice/Tela-icon-theme /tmp/tela
    cd /tmp/tela
    ./install.sh
    sudo pacman -S --needed --noconfirm konsole dolphin plasma-login-manager
    sudo systemctl enable --force plasmalogin.service
    echo "Installation complete"
}

install_gnome() {
    echo "Installing GNOME"
    sudo pacman -S gnome --noconfirm
    flatpak install flathub --system com.mattjakeman.ExtensionManager -y
    GNOME_EXTENSIONS=(
      "blur-my-shell@aunetx"
      "accent-directories@taiwbi.com"
      "gtk4-ding@smedius.gitlab.com"
      "dash-to-dock@micxgx.gmail.com"
      "gsconnect@andyholmes.github.io"
      "appindicatorsupport@rgcjonas.gmail.com"
      "rounded-window-corners@fxgn"
      "quick-settings-audio-panel@rayzeq.github.io"
      "user-theme@gnome-shell-extensions.gcampax.github.com"
)
  for ext in "${GNOME_EXTENSIONS[@]}"; do
      install_gnome_extension "$ext"
  done
    sudo systemctl enable gdm
    echo "Installation complete"
}

install_mango() {
    echo "Instalowanie Mango Window Manager"
    sudo pacman -S mangowm rofi waybar swaybg pamixer --noconfirm
    git clone https://github.com/zcharka/mango-configs.git "$home/.config/mango"

    echo "Installation complete"
}

install_linexinbar() {
    echo "Installing LinexinBar"
    sudo pacman -S lxb-desktop cedm --noconfirm
    echo "Installation complete"
}


PS3="Select desktop environment: "

select desktop in \
    "KDE Plasma" \
    "GNOME" \
    "Mango Window Manager" \
    "LinexinBar"
do
    case "$REPLY" in
        1)
            install_plasma
            break
            ;;
        2)
            install_gnome
            break
            ;;
        3)
            install_mango
            break
            ;;
        4)
            install_linexinbar
            break
            ;;
        *)
            echo "Incorrect. Choose 1-4"
            ;;
    esac
done
