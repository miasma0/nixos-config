{
  inputs = {
    # PII from config files
    private.url = "path:./private";

    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # User-level program configuration
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pinned in flake.lock. Provides pacakge, nixosModules, homeModules
    noctalia.url = "github:noctalia-dev/noctalia";

    # Official Noctalia plugins, pinned in flake.lock
    noctalia-plugins = {
      url = "github:noctalia-dev/official-plugins";
      flake = false;
    };

    # File manager
    luciole.url = "github:noctalia-dev/luciole/cachix";

    # Firefox extensions (pywalfox, uBlock Origin)
    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Battery management
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };


  outputs = inputs@{ nixpkgs, home-manager, noctalia, luciole, private, ... }:
    let
      identity = private.lib.identity;
    in
    {
      nixosConfigurations.${identity.hostname} = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs identity; };
        modules = [
          ./configuration.nix
          ./hosts/${identity.machine}
          noctalia.nixosModules.default
          luciole.nixosModules.default
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs identity; };
            home-manager.users.${identity.username} = import ./home.nix;
          }
        ];
      };
    };
}
