# antigravity-cli.nix — Antigravity CLI (agy): https://antigravity.google/product/antigravity-cli/
{ pkgs, ... }:
{
  environment.systemPackages = [
    (pkgs.stdenv.mkDerivation {
      pname = "antigravity-cli";
      version = "1.5.32";
      src = pkgs.fetchurl {
        url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.32-6473668667244544/linux-x64/cli_linux_x64.tar.gz";
        sha256 = "0nssngzlc95d8c1hayg8jb4aqp71fliw02ilszak3pg0958bwzp2";
      };
      sourceRoot = ".";
      nativeBuildInputs = [ pkgs.autoPatchelfHook ];
      installPhase = ''
        mkdir -p $out/bin
        cp antigravity $out/bin/agy
      '';
    })
  ];
}
