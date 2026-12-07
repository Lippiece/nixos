# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).
{
  lib,
  inputs,
  pkgs,
  ...
}: let
  mail = "lippiece@vivaldi.net";
  user = "lippiece";
  smtphost = "smtp.vivaldi.net";
  smtpport = 465;
in {
  boot = {
    # Use the systemd-boot EFI boot loader.
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
    kernelPackages = pkgs.linuxPackages_latest;

    kernel.sysctl = {
      "net.core.rmem_max" = 7500000;
      "net.core.wmem_max" = 7500000;
      "net.ipv4.tcp_congestion_control" = "bbr";
    };

    kernelParams = [
      "zswap.enabled=1" # enables zswap
      "zswap.compressor=lz4" # compression algorithm
      "zswap.max_pool_percent=20" # maximum percentage of RAM that zswap is allowed to use
      "zswap.shrinker_enabled=1" # whether to shrink the pool proactively on high memory pressure
    ];

    initrd.luks.devices.cryptroot.device = "/dev/disk/by-uuid/d97cee83-4277-4653-bf49-9280b6dcd10a";
  };

  nixpkgs.config.allowUnfree = true;

  time.timeZone = "Etc/GMT-7";

  services = {
    pipewire = {
      enable = true;
      pulse.enable = true;
      alsa.enable = true;
      jack.enable = true;
      extraConfig.pipewire."virtual-combine-all-sinks" = {
        "context.modules" = [
          {
            name = "libpipewire-module-combine-stream";
            args = {
              "combine.mode" = "sink";
              "node.name" = "virtual_combine_all_sinks";
              "node.description" = "All sinks (virtual)";
              "combine.latency-compensate" = true;
              "combine.props" = {
                "audio.position" = ["FL" "FR"];
              };
              "stream.props" = {};
              "stream.rules" = [
                {
                  matches = [
                    # any of the items in matches needs to match, if one does,
                    # actions are emitted.
                    {
                      # all keys must match the value. ! negates. ~ starts regex.
                      #node.name = "~alsa_input.*"
                      "media.class" = "Audio/Sink";
                    }
                  ];
                  actions.create-stream = {};
                }
              ];
            };
          }
        ];
      };
    };
    libinput = {
      enable = true;
      touchpad = {
        horizontalScrolling = true;
        naturalScrolling = true;
        middleEmulation = true;
        clickMethod = "buttonareas";
        scrollMethod = "edge";
        tapping = false;
      };
    };

    xserver.enable = true;
    displayManager = {
      sddm = {
        enable = true;
        autoNumlock = true;
        wayland.enable = true;
      };
    };
    desktopManager.plasma6.enable = true;
    openssh.enable = true;
    dnsproxy = {
      enable = true;
      settings = {
        bootstrap = [
          "tls://8.8.8.8"
        ];

        upstream = [
          "quic://lipguard.lippiece.cc"
          # "tls://8.8.8.8"
          # "https://doh.dns.sb/dns-query"
          # "https://doh.sb/dns-query"
          # "https://dns.mullvad.net/dns-query"
          # "https://unfiltered.adguard-dns.com/dns-query"
        ];
      };

      # Additional launch flags
      # flags = [ "--verbose" ];
    };

    # automatic-timezoned.enable = true;

    # Load nvidia driver for Xorg and Wayland
    xserver.videoDrivers = ["nvidia"];

    btrfs.autoScrub.enable = true;

    beesd.filesystems = {
      root = {
        spec = "/";
        hashTableSizeMB = 1024;
        verbosity = "crit";
        extraOptions = ["--loadavg-target" "5.0"];
      };
    };
  };

  # Enable touchpad support (enabled default in most desktopManager).
  environment = {
    shells = [pkgs.elvish];
    sessionVariables = {
      LIBVA_DRIVER_NAME = "iHD";
      EDITOR = "nvim";
      BROWSER = "firefox-nightly";
      MANPAGER = "nvim +Man!";
      SHELL = lib.getExe pkgs.elvish;
      # use less with wraps for journalctl
      SYSTEMD_LESS = "FRXMK";
    };
    etc."xdg/kcminputrc".text = ''
      [Keyboard]
      NumLock=0
    '';
    systemPackages = with pkgs; [
      # Essential
      wget
      bat
      unar
      git
      ripgrep
      fzf
      kdotool
      gcc
      vlc
      btop
      glances
      unzip
      tree
      fish
      nodejs_latest

      # Libs & tools
      icu
      kdePackages.kaccounts-providers
      kdePackages.kaccounts-integration
      kdePackages.accounts-qt
      kdePackages.kdepim-addons
      kdePackages.signond
      kdePackages.akonadi
      kdePackages.qtwebengine
      sqlite
      mariadb
      libinput
      libnotify
      inotify-tools
      kdePackages.qtimageformats
      libwebp

      # For `pactl`
      pulseaudio
    ];
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.lippiece = {
    isNormalUser = true;
    extraGroups = ["wheel" "sudo"]; # Enable ‘sudo’ for the user.
    # packages = with pkgs; [
    # ];
    hashedPasswordFile = "/persist/pass";
    shell = pkgs.elvish;
  };
  users.defaultUserShell = pkgs.elvish;
  users.mutableUsers = false;

  # List packages installed in system profile.

  # Some Programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  programs = {
    mtr.enable = true;
    gnupg.agent = {
      enable = true;
      settings = {
        default-cache-ttl = 86400;
        max-cache-ttl = 86400;
      };
    };
    ssh.startAgent = true;
    fish = {
      enable = false;
      # generateCompletions = true;
      # useBabelfish = true;
    };
    # neovim = {
    #   enable = true;
    #   defaultEditor = true;
    #   viAlias = true;
    #   vimAlias = true;
    #   withNodeJs = true;
    # };
    nix-ld.enable = true;
    appimage = {
      enable = true;
      binfmt = true;
    };
    lazygit.enable = true;
    nh = {
      package = inputs.nh.packages.${pkgs.stdenv.hostPlatform.system}.nh;
      enable = true;
      clean.enable = true;
      clean.extraArgs = "--keep 2 --keep-since 1d";
      clean.dates = "weekly";
      flake = "/home/lippiece/.config/nixos";
    };
    nix-index = {
      enable = true;
    };
    npm.enable = true;
    dconf.enable = true;
    firefox = {
      package = inputs.firefox.packages.${pkgs.stdenv.hostPlatform.system}.firefox-nightly-bin;
      enable = true;
      nativeMessagingHosts.packages = with pkgs; [kdePackages.plasma-browser-integration tridactyl-native];
      preferences = {
        "widget.use-xdg-desktop-portal.file-picker" = 1;
      };
    };
    kde-pim = {
      enable = true;
    };
    msmtp = {
      enable = true;
      accounts = {
        ${mail} = {
          auth = true;
          tls = true;
          tls_starttls = false;
          from = mail;
          port = smtpport;
          host = smtphost;
          user = user;
          passwordeval = "${pkgs.libsecret}/bin/secret-tool lookup mail ${mail}";
        };
      };
    };
    command-not-found.enable = false;
    steam = {
      enable = true;
      package = pkgs.steam.override {
        extraPkgs = pkgs:
          with pkgs; [
            unrar
            p7zip
            alsa-lib.out
            libsForQt5.libqtpas.out
            at-spi2-atk.out
            cairo.out
            cups.lib
            dbus.lib
            expat.out
            glib.out
            gtk3.out
            libdrm.out
            libgbm.out
            libxkbcommon.out
            nspr.out
            nss.out
            pango.out
            libX11.out
            libXcomposite.out
            libXdamage.out
            libXext.out
            libXfixes.out
            libXrandr.out
            libxcb.out

            libXcursor.out
            libXi.out
            libXinerama.out
            libXrender.out
            libGL.out

            SDL2.out
            SDL2_image.out
            SDL2_mixer.out
            SDL2_ttf.out
            libgcc.lib
            udev

            freetype.out
            libz.out
          ];
      };
    };

    gamescope = {
      enable = true;
      capSysNice = true;
    };

    throne = {
      enable = true;
      tunMode.enable = true;
      tunMode.setuid = true;
    };
  };

  qt = {
    enable = true;
    platformTheme = "kde";
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.

  networking = {
    hostName = "mothership";
    extraHosts = ''
      192.168.0.1         mwlogin.net

      192.168.0.100       cumulonimbus lipcloud.ydns.eu lipsearch.lippiece.cc warden.lippiece.cc lipgit.lippiece.cc lipguard.lippiece.cc continuwuity.lippiece.cc lippiece.cc liprss.lippiece.cc matrixrtc.lippiece.cc roundcube.lippiece.cc spindle.lippiece.cc tangled.lippiece.cc warden.lippiece.cc
      192.168.10.100      cumulonimbus lipcloud.ydns.eu lipsearch.lippiece.cc warden.lippiece.cc lipgit.lippiece.cc lipguard.lippiece.cc continuwuity.lippiece.cc lippiece.cc liprss.lippiece.cc matrixrtc.lippiece.cc roundcube.lippiece.cc spindle.lippiece.cc tangled.lippiece.cc warden.lippiece.cc

      192.168.0.201       yuos
      192.168.10.201      yuos
    '';

    firewall.enable = false;

    networkmanager.enable = true;
    # networking.networkmanager.dns = "systemd-resolved";
    networkmanager.dns = "none";
    nameservers = ["127.0.0.1"];

    useDHCP = lib.mkDefault true;
    enableIPv6 = false;
  };

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete `configuration.nix`.
  # system.copySystemConfiguration = true;

  system = {
    autoUpgrade = {
      flake = inputs.self.outPath;
      flags = [
        "--print-build-logs"
        "--commit-lock-file"
      ];
      dates = "daily";
      operation = "switch";
      persistent = true;
      enable = true;
      runGarbageCollection = true;
    };

    # Most users should NEVER change this value after the initial install, for any reason,
    stateVersion = "25.05";
  };

  home-manager = {
    extraSpecialArgs = {
      inherit inputs;
    };
    useUserPackages = true;

    users.lippiece = ../home-manager/home.nix;
  };

  i18n = {
    extraLocales = ["ru_RU.UTF-8/UTF-8"];
    defaultLocale = "en_GB.UTF-8";
  };

  fonts = {
    packages = with pkgs; [
      maple-mono.truetype-autohint
      inter-nerdfont
      nerd-fonts.symbols-only
      nerd-fonts.liberation

      noto-fonts
      noto-fonts-cjk-serif
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
    ];
    fontDir.enable = true;
    fontconfig = {
      enable = true;
      defaultFonts = {
        serif = ["Inter Variable" "Noto Serif"];
        sansSerif = ["Inter Variable" "Noto Sans"];
        monospace = ["Maple Mono"];
        emoji = ["Noto Color Emoji"];
      };
    };
    enableDefaultPackages = true;
  };

  nix = {
    optimise = {
      automatic = true;
      persistent = true;
      dates = "daily";
    };
    settings = {
      experimental-features = ["nix-command" "flakes"];
      max-jobs = 3;
      cores = 4;
      auto-optimise-store = true;
      keep-going = true;
    };
    package = pkgs.lixPackageSets.latest.lix;
    nixPath = ["nixpkgs=${inputs.nixpkgs}"];
    extraOptions = ''
      use-xdg-base-directories = true
    '';
  };

  # Enable common container config files in /etc/containers
  virtualisation = {
    # containers.enable = true;

    # podman = {
    #   enable = true;
    #
    #   # Create a `docker` alias for podman, to use it as a drop-in replacement
    #   dockerCompat = true;
    #
    #   # Required for containers under podman-compose to be able to talk to each other.
    #   defaultNetwork.settings.dns_enabled = true;
    #   autoPrune = {
    #     enable = true;
    #     dates = "weekly";
    #   };
    # };
  };

  security = {
    pam = {
      services.login.enableKwallet = lib.mkForce false;
      loginLimits = [
        {
          domain = "@users";
          type = "soft";
          item = "priority";
          value = "1";
        }
      ];
    };
    sudo.extraConfig = ''
      Defaults timestamp_timeout=7200
    '';
  };

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      kdePackages.xdg-desktop-portal-kde
    ];
  };

  systemd = {
    services = {
      nixos-upgrade = {
        serviceConfig.EnvironmentFile = "/home/lippiece/.config/nixos/.env";
        serviceConfig.WorkingDirectory = "/home/lippiece/.config/nixos";
        serviceConfig.ExecStartPre = ["/run/current-system/sw/bin/nix flake update"];
        unitConfig = {
          After = ["dnsproxy.service"];
          Wants = ["dnsproxy.service"];
        };
      };
    };

    timers = {
      nixos-upgrade.timerConfig.WakeSystem = "yes";
      nix-optimise.timerConfig.WakeSystem = "yes";
    };
  };

  # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
  # (the default) this is the recommended approach. When using systemd-networkd it's
  # still possible to use this option, but it's recommended to use it in conjunction
  # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
  # networking.interfaces.enp6s0.useDHCP = lib.mkDefault true;
  # networking.interfaces.wlp0s20f3.useDHCP = lib.mkDefault true;

  # Enable OpenGL
  hardware = {
    enableAllFirmware = true;
    bluetooth.enable = true; # enables support for Bluetooth
    bluetooth.powerOnBoot =
      true; # powers up the default Bluetooth controller on boot

    nvidia = {
      # open = lib.mkOverride 990 (nvidiaPackage ? open && nvidiaPackage ? firmware);
      open = true;

      prime = {
        intelBusId = "PCI:0:2:0";
        nvidiaBusId = "PCI:1:0:0";

        # Needed for finegrained power management to work
        offload = {
          enable = true;
          enableOffloadCmd = true;
        };
      };

      # modesetting.enable = true;

      # Causes sleep and suspend to fail.
      # powerManagement.enable = true;

      # Fine-grained power management. Turns off GPU when not in use.
      # powerManagement.finegrained = true;

      nvidiaSettings = false;

      # Optionally, you may need to select the appropriate driver version for your specific GPU.
      # package = config.boot.kernelPackages.nvidiaPackages.beta;
    };

    graphics = {
      enable = true;
      extraPackages = with pkgs; [
        intel-media-driver # LIBVA_DRIVER_NAME=iHD
        # intel-vaapi-driver # LIBVA_DRIVER_NAME=i965 (older but works better for Firefox/Chromium)
      ];
    };
  };

  swapDevices = [
    {
      device = "/swapfile";
      size = 16 * 1024; # 16GB
    }
  ];
}
