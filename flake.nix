{
  description = "desktop and server configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";
	home-manager = {
		url = "github:nix-community/home-manager/release-26.11";
		inputs.nixpkgs.follows = "nixpkgs";	
	};
	stylix = {
	    # url = "github:canavan-a/stylix/stable-base";
		url = "github:nix-community/stylix/release-26.11";
	    inputs.nixpkgs.follows = "nixpkgs";
	};
	home-server.url = "github:canavan-a/home-server"; 
	open-lock.url = "github:canavan-a/open-lock";
	claude-code.url = "github:sadjow/claude-code-nix";
		fleetman.url = "github:canavan-a/fleetman";
	spinnyfetch.url = "github:canavan-a/spinnyfetch";
	horus-33 = {
		url = "github:canavan-a/horus-33";
		inputs.nixpkgs.follows = "nixpkgs";
	};
	super-matrix = {
		url = "github:canavan-a/super-matrix";
		inputs.nixpkgs.follows = "nixpkgs";
	};
  };


  outputs = { self, nixpkgs, home-manager, stylix, home-server, open-lock, fleetman, nixpkgs-unstable, horus-33, super-matrix, ... } @ inputs:
  	let 
  	unstable = import nixpkgs-unstable {
  		system = "x86_64-linux";
  		config.allowUnfree = true;
  	};
	serverBase = [
		./common.nix
		./modules/server.nix
		./modules/micro.nix
		home-manager.nixosModules.home-manager
	];
	in
	{
	nixosConfigurations = {
		desktop = nixpkgs.lib.nixosSystem {
			system = "x86_64-linux";
			specialArgs = {inherit inputs unstable fleetman; };
			modules = [
				./common.nix
				./hardware-configuration-desktop.nix
				./modules/desktop.nix
				./modules/cb-cli.nix
				./modules/work.nix
				./modules/dir.nix
				./modules/micro.nix
				./modules/mqtt-broker.nix
				./modules/5gbandforce.nix
				./modules/claude-code-router.nix
				./modules/antigravity-cli.nix
				./cloudflare/cf.nix
				home-manager.nixosModules.home-manager
				stylix.nixosModules.stylix
				open-lock.nixosModules.default
			];
		};
		   laptop = nixpkgs.lib.nixosSystem {
                        system = "x86_64-linux";
                        specialArgs = {inherit inputs unstable fleetman; };
                        modules = [
                                ./common.nix
                                ./hardware-configuration-laptop.nix
                                ./modules/desktop.nix
                                ./modules/cb-cli.nix
                                ./modules/work.nix
                                ./modules/dir.nix
                                ./modules/micro.nix
                                ./modules/mqtt-broker.nix
                                ./modules/5gbandforce.nix
                                ./modules/claude-code-router.nix
                                ./modules/antigravity-cli.nix
                                ./cloudflare/cf.nix
                                home-manager.nixosModules.home-manager
                                stylix.nixosModules.stylix
                                open-lock.nixosModules.default
                        ];
                };

		server = nixpkgs.lib.nixosSystem {
			system = "x86_64-linux";
			modules = serverBase ++[
				./hardware-configuration-M70s.nix
				./cloudflare/cf.nix
			];	
		};
		homeServer = nixpkgs.lib.nixosSystem {
			system = "x86_64-linux";
			modules = serverBase ++ [
				./hardware-configuration-M70s.nix
				./cloudflare/cf.nix
				home-server.nixosModules.default
				{ 
					services.home-server.streamer.enable = true;	
				}
			];
		};

		webserver = nixpkgs.lib.nixosSystem {
			system = "x86_64-linux";
			modules = serverBase ++ [
				./hardware-configuration-webserver.nix
				# hardware configuration file here
				super-matrix.nixosModules.relay
				{
					services.supermatrix-relay = {
						enable = true;
						serverUrl = "https://supermatrix.charlesragone.com";
						tokenFile = "/home/charlie/.supermatrix-relay-token";
					};
					systemd.services.supermatrix-relay.unitConfig.ConditionPathExists = "/home/charlie/.supermatrix-relay-token";
					services.openssh.extraConfig = ''
						Match Address 127.0.0.1,::1
							PasswordAuthentication yes
					'';
				}
			];
		};

		neo = nixpkgs.lib.nixosSystem {
			system = "x86_64-linux";
			modules = serverBase ++ [
				./hardware-configuration-neo.nix
				./cloudflare/cf.nix
				./modules/mqtt-broker.nix
				horus-33.nixosModules.default
				open-lock.nixosModules.default
				./modules/neoHomeServer.nix
			];
		};

		wrx = nixpkgs.lib.nixosSystem {
			system = "x86_64-linux";
			modules = serverBase ++ [
				./hardware-configuration-wrx.nix
				./cloudflare/cf.nix
				./modules/wrx80-local-ai.nix
			];
		};

		# Bootable installer ISO: nix build .#installer-iso, then boot and run `autoinstall`.
		installer = nixpkgs.lib.nixosSystem {
			system = "x86_64-linux";
			specialArgs = { inherit self; };
			modules = [ ./modules/installer-iso.nix ];
		};

		# Generic, reusable Pi 5 host: build once, `dd` the resulting sdImage
		# to as many Pi 5 boards/SD cards as you want. Built against
		# nixpkgs-unstable rather than our usual nixpkgs (26.05) because Pi 5
		# support (mainline kernel dtbs + u-boot config.txt) only landed in
		# nixpkgs on 2026-07-03 and hasn't been backported to 26.05 yet. Uses
		# nixpkgs' own generic aarch64 sd-image module (mainline kernel +
		# u-boot + extlinux) -- the same mechanism the official NixOS
		# nixos-unstable aarch64 SD image uses, so flashing that official
		# image first and later `nixos-rebuild switch --flake`-ing to this
		# host from the Pi itself is a same-bootloader-scheme switch, not a
		# cross-bootloader one.
		raspi5 = nixpkgs-unstable.lib.nixosSystem {
			system = "aarch64-linux";
			specialArgs = { inherit inputs; };
			modules = [
				./common.nix
				./modules/dir.nix
				./modules/micro.nix
				./modules/raspi5.nix
				super-matrix.nixosModules.relay
				home-manager.nixosModules.home-manager
			];
		};

	};
	# Interactive installer: nix build .#installer-iso
	# Hands-off per-host installer: nix build .#installer-<host>  (e.g. installer-webserver)
	packages.x86_64-linux = {
		installer-iso = self.nixosConfigurations.installer.config.system.build.isoImage;
	} // builtins.listToAttrs (map (h: {
		name = "installer-${h}";
		value = (nixpkgs.lib.nixosSystem {
			system = "x86_64-linux";
			specialArgs = { inherit self; };
			modules = [ ./modules/installer-iso.nix { installer.host = h; } ];
		}).config.system.build.isoImage;
	}) [ "desktop" "laptop" "server" "homeServer" "neo" "wrx" "webserver" ]);
  };
}
