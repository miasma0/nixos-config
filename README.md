# 0. Pre-requisite knowledge
There will be placeholders within some of these files, make sure you lookout for them.
- <username>
- <hostname>
- <machine>
- <name>
- <email>

---

# 1. Initial setup
You want to install a headless NixOS installation on your machine. Once you boot into Nix, you'll want to setup git, so run the following commands.
'''bash
nix-shell -p git
git config --global credential.helper "cache --timeout=3600"
mkdir -p ~/.config/nix
git clone https://codeberg.org/schedio/nixos-config ~/.config/nix  # <repo-url>
cd ~/.config/nix
'''
Do not leave nix-shell until step 4 is complete. 

---

# 2. Configure device-specific files

### 2a. Hardware configuration
'''bash
mkdir -p hosts/<machine>
cp /etc/nixos/hardware-configuration.nix hosts/<machine>/
'''

### 2b. Copy LUKS line
'''bash
grep -n "boot.initrd.luks" /etc/nixos/configuration.nix
'''

### 2c. Paste LUKS line
Make the file default.nix under hosts/<machine>/ and append the following
'''nix
{ ... }:
{
  imports = [ ./hardware-configuration.nix ];

  # -- Encryption -- paste the line from 2b here
  boot.initrd.luks.devices."luks-XXXX".device = "/dev/disk/by-uuid/XXXX";
}
'''
For laptops, don't forget to add the power, sleep, and Noctalia modules. 

### 2d. Check 'stateVersion'
'''bash
grep stateVersion /etc/nixos/configuration.nix
grep -rn stateVersion ~/.config/nix --include='*.nix'
'''
If there is a difference or no results appear, edit 'hosts/<machine>/default.nix' and add the folowing line inside the outer '{ }'
'''nix
system.stateVersion = "XX.YY";   # the value from the first grep
'''

---

# 3. Create /etc/private
This will hold all personally identifiable information, this is kept out of the repo
'''bash
sudo mkdir -p /etc/private
sudo nano /etc/private/flake.nix
'''
Edit flake.nix using the template found in ~/.config/nix/examples/etc_private_flake.nix

By no circumstances should you add passwords or keys in this file

Run the following lines to make /etc/private/flake.nix read and writable. 
'''bash
sudo chmod 755 /etc/private
sudo chmod 644 /etc/private/flake.nix
'''

---

# 4. Stage and build
'''bash
git add --all
git status
sudo env PATH="$PATH" NIX_CONFIG="experimental-features = nix-command flakes
extra-substituters = https://noctalia.cachix.org
extra-trusted-public-keys = noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=" \
  nixos-rebuild boot --flake .#<hostname> --override-input private path:/etc/private
'''
Don't forget to replace '.#<hostname> with the desired hostname, same as the one filled out in /etc/private/flake.nix. After you run the three command you should reboot. 

Once you successfully boot, use 'rebuild' or 'rebuild update'. 

---

# 5. Manual setup
Logins and syncing will need manual intervention unfortunately. 
**Accounts and apps**
- Mullvad: `mullvad account login`, then `sudo systemctl restart mullvad-settings` and check with `mullvad status`.
- Firefox: Restart afterwards so theme can be enabled. 
- Thunderbird: 
- Signal:
- Slack: 
- MAL: Komikku
- Steam: 
- KeePassXC: copy your database from backup and open it.
 
**Syncthing**
1. Open http://127.0.0.1:8384 and go to Actions, then Show ID.
2. On your phone, add that ID as a new device.
3. On your phone, share the notes folder with it.
4. Wait for `~/documents/chronicon` to fill before writing new notes.

