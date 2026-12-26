{ config, pkgs, lib, modulesPath, self, ... }:
{
	imports = [ (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix") ];

	nix.settings.experimental-features = [ "nix-command" "flakes" ];
	networking.networkmanager.enable = true;
	networking.wireless.enable = lib.mkForce false;
	services.openssh.enable = true;
	image.fileName = lib.mkForce "nixos-config-installer.iso";

	# Whole repo baked into the ISO.
	environment.etc."nixos-config".source = self;

	environment.systemPackages = [
		pkgs.git
		pkgs.parted
		(pkgs.writeShellScriptBin "autoinstall" (builtins.readFile ../scripts/autoinstall.sh))
	];

	environment.etc."issue.d/autoinstall.issue".text = "\nRun:  autoinstall   (or: autoinstall <host> <disk>)\n\n";
	programs.bash.interactiveShellInit = ''
		echo "Run 'autoinstall' to install this flake (hosts: desktop laptop server homeServer neo wrx)"
	'';
}
