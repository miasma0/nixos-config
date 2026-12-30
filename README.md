# NixOS configuration (desktop and laptop)

## What this is
NixOS builds a whole system from text files. You edit the files, run one command, and the system matches them. If something breaks, reboot and pick the previous entry in the boot menu.

| Term | Meaning |
|---|---|
| Flake (`flake.nix`) | Entry point. Lists where software comes from. |
| `flake.lock` | Exact versions of those sources, so both machines build the same thing. |
| NixOS module | System settings (boot, network, users). |
| Home Manager | Your user settings (shell, apps, keybindings). |
| Host | One machine's folder under `hosts/`. Its values win over shared ones. |

The desktop environment is **Sway** (window manager) with **Noctalia** (bar, launcher, notifications, colors taken from the wallpaper).

## Project structure
```text
~/.config/nix
├── flake.nix, flake.lock        sources and versions
├── configuration.nix            system settings, both machines
├── home.nix                     user settings, both machines
├── rebuild.nix                  the `rebuild` command
├── modules/home
│   ├── noctalia/                shell and theming (self-contained)
│   │   ├── default.nix
│   │   ├── templates/           Pywalfox and LibreOffice colors
│   │   ├── plugins/battery/     battery panel (enabled on laptop)
│   │   └── wallpapers/          the one committed wallpaper
│   ├── sway.nix                 keybindings, monitors
│   ├── firefox.nix              `main` and `school` profiles
│   └── notes.nix                zk notes, Syncthing
├── hosts
│   ├── desktop/                 NVIDIA, SATA drive
│   │   ├── default.nix          system settings
│   │   ├── home.nix             user settings
│   │   ├── hardware-configuration.nix
│   │   └── sway-outputs         monitor layout
│   └── laptop/                  ThinkPad T480, power saving
│       ├── default.nix
│       ├── home.nix
│       ├── hardware-configuration.nix
│       └── sway-outputs
├── private/                     placeholder; real values in /etc/private
└── example/                     template for /etc/private/flake.nix
```

## Everyday use
| Command or key | Does |
|---|---|
| `rebuild` | Pull, build, commit, switch, push |
| `rebuild update` | Same, after updating software versions |
| `battery` | Charge and health per pack (laptop) |
| `nwg-displays` | Arrange monitors |
| Super+Enter | Terminal |
| Super+d | Launcher |
| Super + backtick | Control center |
| Super+Tab / Super+Shift+Tab | Next / previous active workspace on this monitor |
| Super+n | Quick note |
| Super+i | Files |
| Print (laptop), Right Alt (desktop) | Screenshot |

Where to change things: a setting for both machines goes in `home.nix` or `modules/`; a setting for one machine goes in `hosts/<device>/`.

Settings changed in the Noctalia window are saved to `~/.local/state/noctalia/settings.toml`, and **override these files**. To keep a change, copy it into Nix, then delete it from that file.

## Install on a new machine
`<machine>` is `desktop` or `laptop`. `<hostname>` is whatever you set in step 3.

1. Install NixOS without a desktop, with flakes used as shown below.
2. Get the repo:
   ```bash
   nix-shell -p git
   git config --global credential.helper "cache --timeout=3600"
   git clone https://codeberg.org/schedio/nixos-config ~/.config/nix
   cd ~/.config/nix
   ```
3. Create the private file from `example/etc_private_flake.nix`. Never put passwords or keys in it.
   ```bash
   sudo mkdir -p /etc/private
   sudo cp example/etc_private_flake.nix /etc/private/flake.nix
   sudo nano /etc/private/flake.nix
   sudo chmod 755 /etc/private
   sudo chmod 644 /etc/private/flake.nix
   ```
4. Use this machine's hardware file:
   ```bash
   cp /etc/nixos/hardware-configuration.nix hosts/<machine>/
   grep -n "boot.initrd.luks" /etc/nixos/configuration.nix
   ```
   In the existing `hosts/<machine>/default.nix`, **replace** the `boot.initrd.luks` line with the one printed. Check that `system.stateVersion` matches a new hardware install before the first build; never change it afterwards.
5. Build and reboot:
   ```bash
   git add --all
   sudo env PATH="$PATH" NIX_CONFIG="experimental-features = nix-command flakes
   extra-substituters = https://noctalia.cachix.org
   extra-trusted-public-keys = noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=" \
     nixos-rebuild boot --flake .#<hostname> --override-input private path:/etc/private
   reboot
   ```

## Manual steps (logins and files not in the repo)
- Mullvad: `mullvad account login`, then `sudo systemctl restart mullvad-settings`.
- Thunderbird, Signal, Slack, Komikku, Steam: sign in.
- KeePassXC: copy your database into `~/documents/.keepass`.
- Pictures: copy icons into `~/pictures/icons` and extra wallpapers into `~/pictures/wallpapers`.
- Syncthing: open http://127.0.0.1:8384, Actions, Show ID. Add it on your phone and share the notes folder. Wait for `~/documents/chronicon` to fill before writing notes.
