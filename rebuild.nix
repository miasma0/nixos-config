{ pkgs, identity, ... }:
{
  programs.git = {
    enable = true;
    settings = {
      credential.helper = "cache --timeout=900";
      user = {
        name = identity.git.name;
        email = identity.git.email;
      };
    };
  };

  home.packages = [
    (pkgs.writeShellApplication {
      name = "rebuild";
      runtimeInputs = [ pkgs.git ];
      text = ''
        cd "$HOME/.config/nix"
        offline=0

        retry_or_local() {
          local what=$1
          shift
          until "$@"; do
            read -rp "$what failed. [r]etry, [l]ocal only, [q]uit: " choice
            case $choice in
              r) ;;
              l) offline=1; return 0 ;;
              *) exit 1 ;;
            esac
          done
        }

        pull() {
          git pull --rebase || { git rebase --abort 2>/dev/null || true; return 1; }
        }

        if [[ -n $(git status --porcelain) ]]; then
          git add --all        # flakes only see tracked files
          git status --short
          if ! nixos-rebuild build --flake . --override-input private path:/etc/private; then
            git reset --quiet  # unstage; your edits are kept
            exit 1
          fi
          read -rp "Commit message (empty cancels): " message
          [[ -n $message ]] || { git reset --quiet; exit 1; }
          git commit -m "$message"
        fi

        retry_or_local "Pull" pull

        nix flake lock
        if [[ ''${1:-} == update ]]; then
          retry_or_local "Update" nix flake update
        fi

        sudo nixos-rebuild switch --flake . --override-input private path:/etc/private

        if ! git diff --quiet -- flake.lock; then
          git commit -m "Update flake.lock" -- flake.lock
        fi
        if (( ! offline )); then
          retry_or_local "Push" git push
        fi
      '';
    })
  ];
}
