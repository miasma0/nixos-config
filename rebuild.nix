{ pkgs, identity, ... }:
{
  programs.git = {
    enable = true;
    settings = {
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
          # --autostash sets your uncommitted edits aside during the pull
          git pull --rebase --autostash || { git rebase --abort 2>/dev/null || true; return 1; }
        }

        retry_or_local "Pull" pull
        if [[ -n $(git diff --name-only --diff-filter=U) ]]; then
          echo "Your edits conflict with the pulled changes. Resolve them first."
          exit 1
        fi

        nix flake lock
        if [[ ''${1:-} == update ]]; then
          retry_or_local "Update" nix flake update
        fi

        git add --all        # flakes only see tracked files
        git status --short
        if ! nixos-rebuild build --flake . --override-input private path:/etc/private; then
          git reset --quiet  # unstage; your edits are kept
          exit 1
        fi
        system=$(readlink -f result)

        git reset --quiet -- flake.lock   # committed separately below
        if ! git diff --cached --quiet; then
          read -rp "Commit message (empty cancels): " message
          [[ -n $message ]] || { git reset --quiet; exit 1; }
          git commit -m "$message"
        fi

        # activate what was just built, without evaluating again
        sudo nixos-rebuild switch --store-path "$system" --no-reexec

        if ! git diff --quiet -- flake.lock; then
          git commit -m "Update flake.lock" -- flake.lock
        fi
        if (( ! offline )); then
          retry_or_local "Push" git push
        fi
      '';    })
  ];
}
