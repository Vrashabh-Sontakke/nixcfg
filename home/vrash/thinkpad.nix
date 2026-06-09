{ pkgs, lib, ... }: {
	imports = [ ./home.nix ../common ];

	nixpkgs.config.allowUnfree = true;

	home.packages = with pkgs; [
		deskflow
		wl-clipboard
	];

	home.activation.copyCoreFonts = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
		mkdir -p "$HOME/.local/share/fonts"
		cp -rf "${pkgs.corefonts}/share/fonts/truetype/." "$HOME/.local/share/fonts/"
		chmod 644 "$HOME/.local/share/fonts"/*.ttf 2>/dev/null || true
	'';
}
