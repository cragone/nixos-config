{ config, pkgs, lib, modulesPath, self, ... }:
{
	imports = [ (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix") ];

	options.installer.host = lib.mkOption {
		type = lib.types.nullOr lib.types.str;
		default = null;
		description = "If set, the ISO installs this flake host automatically on boot.";
	};

	config = {
		nix.settings.experimental-features = [ "nix-command" "flakes" ];
		networking.networkmanager.enable = true;
		networking.wireless.enable = lib.mkForce false;
		services.openssh.enable = true;
		image.fileName = lib.mkForce (
			if config.installer.host == null then "nixos-config-installer.iso"
			else "nixos-${config.installer.host}-installer.iso");

		# Whole repo baked into the ISO.
		environment.etc."nixos-config".source = self;

		environment.systemPackages = [
			pkgs.git
			pkgs.parted
			(pkgs.writeShellScriptBin "autoinstall" (builtins.readFile ../scripts/autoinstall.sh))
		];

		# Auto-start on the first console login (tty1 autologin on the live ISO).
		programs.bash.loginShellInit = lib.mkIf (config.installer.host != null) ''
			if [ "$(tty)" = /dev/tty1 ] && [ ! -e /tmp/.autoinstall-ran ]; then
				touch /tmp/.autoinstall-ran
				autoinstall --auto ${config.installer.host} || echo "Install did not finish. Re-run: autoinstall --auto ${config.installer.host}"
			fi
		'';
		programs.bash.interactiveShellInit = lib.mkIf (config.installer.host == null) ''
			echo "Run 'autoinstall' to install this flake (hosts: desktop laptop server homeServer neo wrx webserver)"
		'';
	};
}
