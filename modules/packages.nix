{ pkgs, inputs, ... }:

{
  # Run unpatched, dynamically linked binaries (prebuilt tools, language-server downloads, ...).
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      SDL
      SDL2
      SDL2_image
      SDL2_mixer
      SDL2_ttf
      SDL_image
      SDL_mixer
      SDL_ttf
      acl
      alsa-lib
      at-spi2-atk
      at-spi2-core
      atk
      attr
      bzip2
      cairo
      cups
      curlWithGnuTls
      curl
      dbus
      dbus-glib
      desktop-file-utils
      e2fsprogs
      expat
      flac
      fontconfig
      freeglut
      freetype
      fribidi
      fuse
      fuse3
      gdk-pixbuf
      glew
      glew_1_10
      glib
      gmp
      gst_all_1.gst-plugins-base
      gst_all_1.gst-plugins-ugly
      gst_all_1.gstreamer
      harfbuzz
      gtk3
      gtk4
      icu
      keyutils.lib
      libGL
      libGLU
      libappindicator
      libcaca
      libcanberra
      libcap
      libclang.lib
      libdbusmenu
      libappindicator-gtk3
      libdrm
      libgcrypt
      libgpg-error
      libidn
      libjack2
      libjpeg
      libmikmod
      libogg
      libpng
      libgbm
      libgccjit
      libglvnd
      libnotify
      libpulseaudio
      librsvg
      libsamplerate
      libthai
      libtheora
      libtiff
      libudev0-shim
      libsodium
      libssh
      libunwind
      libusb1
      libuuid
      libv4l
      libvdpau
      libvorbis
      libvpx
      libxcrypt-legacy
      libxkbcommon
      libxml2
      mesa
      nspr
      nss
      openssl
      p11-kit
      pango
      pixman
      python3
      raylib
      speex
      pipewire
      stdenv.cc.cc
      tbb
      udev
      systemd
      util-linux
      vulkan-loader
      wayland
      libice
      libsm
      libx11
      libxscrnsaver
      libxcomposite
      libxcursor
      libxdamage
      libxext
      libxfixes
      libxft
      libxi
      libxinerama
      libxmu
      libxrandr
      libxrender
      libxt
      libxtst
      libxxf86vm
      libpciaccess
      libxcb
      libxcb-util
      libxcb-image
      libxcb-keysyms
      libxcb-render-util
      libxcb-wm
      xkeyboard-config
      xz
      zlib
    ];
  };

  environment.systemPackages = with pkgs; [
    neovim
    git
    rom # output monitor used by nh
    wget
    lshw
    worktrunk
    got
    yt-dlp
    mpv
    mangohud
    flacon

    # Archives
    unrar
    unzip
    zip
    unar

    # CLI
    ripgrep
    fd
    jq
    file
    flac

    squeezelite
    efibootmgr
    btrfs-progs
    iw
    playerctl
    iotop
    htop
    procps
    traceroute
    dnsutils
    proton-vpn-cli
    # The Python project is named proton-vpn-gtk-app. Drop when nixpkgs#607213 is in nixos-unstable.
    (proton-vpn.overridePythonAttrs { dontCheckPythonMetadata = true; })
    ntfs3g
    (python3.withPackages (
      pp: with pp; [
        pyyaml
        requests
      ]
    ))
    rustup
    protonup-rs
    gnumake
    lsof
    hotspot
    samply

    (hunspell.withDicts (
      dicts: with dicts; [
        en_AU
        en_CA
        en_GB-ise
        en_US
      ]
    ))
    poppler-utils
    xdg-dbus-proxy
    mise
    inputs.nix-auth.packages.${pkgs.stdenv.hostPlatform.system}.default

    # Hardware
    amdgpu_top
    ddcutil
    exfatprogs
    tpm2-tools
    yubikey-manager
    perf
    perf-tools

    # Desktop and theming
    adw-gtk3
    papirus-icon-theme
    vanilla-dmz
    qtengine
    darkly
    gearlever

    # Commands the Caelestia dots run.
    inputs.caelestia-shell.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.caelestia-shell.inputs.caelestia-cli.packages.${pkgs.stdenv.hostPlatform.system}.default
    cliphist
    trash-cli
    gammastep

    # Containers
    podman-compose
    # ARM translation (libhoudini/libndk): run `sudo waydroid_script`.
    inputs.waydroid-script.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
