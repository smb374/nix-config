# Hjem user module (hjem.users.poyehchen on NixOS, hjemConfigurations.poyehchen standalone).
# Only Hjem options here; system-level settings go in ../default.nix.
{
  config,
  lib,
  pkgs,
  dotfiles,
  ...
}:
let
  gpgKey = "0A507FC2325D77EA";
  gpgFingerprint = "225E808C4DFA1DFA3CF686570A507FC2325D77EA";
in
{
  imports = [
    ./shell.nix
    ./theming.nix
    ./hyprland.nix
  ];

  # Out-of-store root for stowed dotfiles: edits in the repo apply without a rebuild.
  _module.args.dotfiles = "${config.directory}/nix-config/dotfiles";

  # CLI only: GUI apps need the host's GL drivers and live in ../default.nix (NixOS).
  packages = with pkgs; [
    # Dev
    gdb
    gef
    clang
    (lib.hiPrio gcc)
    cmake
    mold
    uv
    go
    bun
    odin
    ols
    nil
    nixfmt-tree
    typescript
    clang-tools

    # CLI
    fzf
    tmux
    bat
    dua
    eza
    ffmpeg
    grim
    slurp
    hyprpicker
    btop-rocm
    imagemagick
    yq-go
    just
    nmap
    nmon
    geoip
    geolite-legacy
    tree-sitter
    nodejs
    asdf-vm
    # wl-clipboard-rs lacks `wl-paste --watch` (cliphist) until its next nixpkgs release.
    wl-clipboard
    gh
    xxd
    yazi
    doggo
    asciinema
    gopls
    regripper
    bubblewrap
    fence
    socat
    pfetch-rs
    fastfetch
    zk
    hugo
    gallery-dl
    herdr-core

    # fish only reads vendor plugin dirs linked into the system profile.
    # Outdated vi-mode test. Drop when nixpkgs#608136 is in nixos-unstable.
    (fishPlugins.pure.overrideAttrs {
      postPatch = ''
        substituteInPlace tests/_pure_prompt_vimode.test.fish \
          --replace-fail "'[N] '(set_color normal)" "'[N]'(set_color --reset)"
      '';
    })
    fishPlugins.fzf-fish
  ];

  files = {
    ".editorconfig".source = "${dotfiles}/editorconfig";

    # gpg refuses a group/world-readable homedir.
    ".gnupg" = {
      type = "directory";
      permissions = "700";
    };
    ".gnupg/gpg.conf".text = ''
      armor
      cert-digest-algo SHA512
      charset utf-8
      default-preference-list SHA512 SHA384 SHA256 AES256 AES192 AES ZLIB BZIP2 ZIP Uncompressed
      fixed-list-mode
      keyid-format 0xlong
      list-options show-uid-validity
      no-comments
      no-emit-version
      no-greeting
      no-symkey-cache
      personal-cipher-preferences AES256 AES192 AES
      personal-compress-preferences ZLIB BZIP2 ZIP Uncompressed
      personal-digest-preferences SHA512 SHA384 SHA256
      require-cross-certification
      s2k-cipher-algo AES256
      s2k-digest-algo SHA512
      throw-keyids
      use-agent
      verify-options show-uid-validity
      with-fingerprint
    '';
    ".npmrc".text = ''
      prefix=/home/poyehchen/.npm-global
    '';
  };

  xdg.config.files."git/config" = {
    generator = lib.generators.toGitINI;
    value = {
      user = {
        name = "Po-Yeh Chen";
        email = "snlk374@gmail.com";
        signingKey = gpgKey;
      };
      tag.gpgSign = true;
      init.defaultBranch = "main";
    };
  };

  # Import the public key and mark it ultimately trusted; both steps are idempotent.
  systemd.services.gpg-import-keys = {
    description = "Import GnuPG public keys";
    wantedBy = [ "default.target" ];
    serviceConfig.Type = "oneshot";
    script = ''
      ${lib.getExe pkgs.gnupg} --batch --import ${../../../keys/0x0A507FC2325D77EA.asc}
      echo "${gpgFingerprint}:6:" | ${lib.getExe pkgs.gnupg} --batch --import-ownertrust
    '';
  };
}
