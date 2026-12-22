home=$(getent passwd "$username" | cut -d: -f6)

echo "Installation script for daily programs by zcharka"

# update
sudo pacman -Syu --no-confirm

#repos
echo "Adding the repos"
# linexin-repo
sudo pacman-key --recv-keys D983B0DF839B8A5E5699BA3499455E14A4CD88E6 --keyserver keyserver.ubuntu.com
sudo pacman-key --lsign-key D983B0DF839B8A5E5699BA3499455E14A4CD88E6
sudo pacman -Sy linexin-keyring --no-confirm

cat <<'EOF' > /etc/pacman.conf
[linexin-repo]
SigLevel = Optional DatabaseOptional TrustedOnly
Server = https://petexy.github.io/linexin-repo/x86_64
EOF

# cachyos
sudo pacman-key --recv-keys F3B607488DB35A47 --keyserver keyserver.ubuntu.com
sudo pacman-key --lsign-key F3B607488DB35A47

sudo pacman -U 'https://mirror.cachyos.org/repo/x86_64/cachyos/cachyos-keyring-20240331-1-any.pkg.tar.zst' \
'https://mirror.cachyos.org/repo/x86_64/cachyos/cachyos-mirrorlist-27-1-any.pkg.tar.zst' \
'https://mirror.cachyos.org/repo/x86_64/cachyos/cachyos-v3-mirrorlist-27-1-any.pkg.tar.zst' \
'https://mirror.cachyos.org/repo/x86_64/cachyos/cachyos-v4-mirrorlist-27-1-any.pkg.tar.zst' \
'https://mirror.cachyos.org/repo/x86_64/cachyos/pacman-7.1.0.r9.g54d9411-6-x86_64.pkg.tar.zst' --noconfirm

cat <<'EOF' > /etc/pacman.conf
[cachyos]
SigLevel = Optional DatabaseOptional TrustedOnly
Include = /etc/pacman.d/cachyos-mirrorlist
EOF

echo "Installationing programs"
# installation
sudo pacman -S librewolf steam discord python protontricks wine filezilla flatpak git base-devel filezilla tailscale vlc prismlauncher protonup-qt btop libreoffice protontricks firefox gimp dnsmasq cmake extra-cmake-modules fastfetch --noconfirm
# AUR (wrappers and programs)
mkdir /tmp/yay
git clone https://aur.archlinux.org/yay.git /tmp/yay
cd /tmp/yay
makepkg -si --noconfirm

yay -S pamac-aur anydesk-bin antigravity hydra-launcher-bin --noconfirm

# flatpak
flatpak install flathub --system io.github.Faugus.faugus-launcher it.mijorus.gearlever org.vinegarhq.Sober -y

# virtualisation
sudo pacman -S --needed --noconfirm libvirt
sudo systemctl enable --now libvirtd 
sudo usermod -aG libvirt "$USER"
sudo virsh -c qemu:///system net-autostart default && sudo virsh -c qemu:///system net-start default

# custom fastfetch
cat <<'EOF' > /$home/.config/fastfetch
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


install_gnome_extensions() {
    pacman -S --needed --noconfirm curl jq unzip dconf glib2

    local shell_pkg_version
    local shell_version

    shell_pkg_version=$(pacman -Q gnome-shell | awk '{print $2}' | sed 's/^[0-9]*://')
    shell_version="${shell_pkg_version%%.*}"

    if [[ ! "$shell_version" =~ ^[0-9]+$ ]]; then
        echo "Unable to determine the GNOME Shell version."
        return 1
    fi

    echo "GNOME Shell detected: $shell_version"

    local extensions=(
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

    local extension_dir="/usr/share/gnome-shell/extensions"
    local -a installed_extensions=()

    mkdir -p "$extension_dir"

    for uuid in "${extensions[@]}"; do
        echo "Downloading: $uuid"

        local info_json
        local download_url
        local tmpdir
        local actual_uuid
        local destination

        if ! info_json=$(curl -fsSL --retry 2 \
            "https://extensions.gnome.org/extension-info/?uuid=${uuid}&shell_version=${shell_version}"); then
            echo "Failed to retrieve information about: $uuid"
            continue
        fi

        download_url=$(jq -r '.download_url // empty' <<< "$info_json")

        if [[ -z "$download_url" ]]; then
            echo "No compatible version: $uuid"
            continue
        fi

        if [[ "$download_url" != http* ]]; then
            download_url="https://extensions.gnome.org${download_url}"
        fi

        tmpdir=$(mktemp -d)

        if ! curl -fsSL --retry 2 "$download_url" -o "$tmpdir/extension.zip" ||
           ! unzip -q "$tmpdir/extension.zip" -d "$tmpdir/unpacked"; then
            echo "Error downloading or unpacking: $uuid"
            rm -rf "$tmpdir"
            continue
        fi

        actual_uuid=$(jq -r '.uuid // empty' "$tmpdir/unpacked/metadata.json" 2>/dev/null)

        if [[ "$actual_uuid" != "$uuid" ]]; then
            echo "Invalid extension UUID: $uuid"
            rm -rf "$tmpdir"
            continue
        fi

        destination="$extension_dir/$uuid"

        rm -rf "$destination"
        mkdir -p "$destination"
        cp -a "$tmpdir/unpacked/." "$destination/"
        chmod -R a+rX "$destination"

        if [[ -d "$destination/schemas" ]]; then
            glib-compile-schemas "$destination/schemas"
        fi

        installed_extensions+=("$uuid")

        rm -rf "$tmpdir"

        echo "Installed: $uuid"
    done

    if (( ${#installed_extensions[@]} == 0 )); then
        echo "No extension has been installed."
        return 1
    fi

    echo "Configuring default active extensions"

    mkdir -p /etc/dconf/profile /etc/dconf/db/local.d

    if [[ ! -f /etc/dconf/profile/user ]]; then
        printf 'user-db:user\nsystem-db:local\n' > /etc/dconf/profile/user
    else
        if ! grep -Fxq 'user-db:user' /etc/dconf/profile/user; then
            sed -i '1i user-db:user' /etc/dconf/profile/user
        fi

        if ! grep -Fxq 'system-db:local' /etc/dconf/profile/user; then
            echo 'system-db:local' >> /etc/dconf/profile/user
        fi
    fi

    {
        echo '[org/gnome/shell]'
        printf 'enabled-extensions=['

        for i in "${!installed_extensions[@]}"; do
            (( i > 0 )) && printf ', '
            printf "'%s'" "${installed_extensions[$i]}"
        done

        echo ']'
    } > /etc/dconf/db/local.d/90-arcos-extensions

    dconf update
}


install_plasma() {
    echo "Instalowanie KDE Plasma"
    sudo pacman -S plasma-desktop
    sudo pacman -S kwin kvantum --noconfirm
    yay -S qt5-tools --noconfirm
    # rounded corners
    mkdir /rmp/rounded-corners
    git clone https://github.com/matinlotfali/KDE-Rounded-Corners /tmp/rounded-corners
    cd KDE-Rounded-Corners /tmp/rounded-corners
    mkdir build
    cd build
    cmake ..
    cmake --build . -j
    sudo make install
    # glass
    git clone https://github.com/4v3ngR/kwin-effects-glass
    cd kwin-effects-glass
    mkdir build
    cd build
    cmake .. -DCMAKE_INSTALL_PREFIX=/usr
    make -j$(nproc)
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
    echo "Installation complete"
}

install_gnome() {
    echo "Instalowanie GNOME"
    sudo pacman -S gnome --noconfirm
    flatpak install flathub --system com.mattjakeman.ExtensionManager -y
    install_gnome_extensions
    echo "Installation complete"
}

install_mango() {
    echo "Instalowanie Mango Window Manager"
    sudo pacman -S mangowm rofi waybar swaybg pamixer --noconfirm
    git clone https://github.com/zcharka/mango-configs &home/.config

    echo "Installation complete"
}

install_linexinbar() {
    echo "Installing LinexinBar"
    sudo pacman -S lxb-desktop cedm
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