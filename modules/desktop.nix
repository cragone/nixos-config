# desktop packages here

{ inputs, config, pkgs, lib, open-lock, unstable, ... }:
{

	nixpkgs.overlays = [ inputs.claude-code.overlays.default ];

	boot.plymouth = {
		enable = true;
		theme = "bear-ascii";
		themePackages = [ (pkgs.callPackage ./plymouth-bear-ascii { }) ];
	};

	environment.variables = {
		EDITOR = "micro";
		VISUAL = "micro";
	};

	environment.systemPackages = with pkgs; [
		# Re-pair the MX Anywhere 3 after it forgets this machine (alias: mouseconnect)
		(writeShellApplication {
			name = "mx-mouse-repair";
			runtimeInputs = [ config.hardware.bluetooth.package util-linux gnugrep gawk coreutils ];
			bashOptions = [ "nounset" ];
			text = builtins.readFile ../scripts/mouseconnect.sh;
		})
		kitty
		hyprcursor
		adwaita-icon-theme
		(brave.override { commandLineArgs = "--enable-unsafe-webgpu"; })
		terraform
		pulsemixer
		hyprpaper
		hypridle
		brightnessctl
		wev
		wl-clipboard
		wtype
		nerd-fonts.jetbrains-mono
		networkmanagerapplet
		libnotify
		glow
		cura-appimage
		orca-slicer
		(google-cloud-sdk.withExtraComponents [ google-cloud-sdk.components.gke-gcloud-auth-plugin ])
		kubectl
		k9s
		kubernetes-helm
		azure-cli
		grimblast
		bruno
		glib
		jira-cli-go
		claude-code
		awscli2
		unstable.pi-coding-agent
		inputs.fleetman.packages.x86_64-linux.fleetman
		inputs.spinnyfetch.packages.x86_64-linux.default
		goose
		ungoogled-chromium
		unstable.brave-origin
		nixd
		lua-language-server
		gopls
		zed-editor
	];
	# expo stuff
	programs.nix-ld.enable = true;
	programs.nix-ld.libraries = with pkgs; [
		glib
		nspr
		nss
		gtk3
		gdk-pixbuf
		cairo
		pango
		atk
		at-spi2-atk
		at-spi2-core
		dbus
		alsa-lib
		cups
		expat
		libdrm
		mesa
		libx11
		libxcomposite
		libxdamage
		libxext
		libxfixes
		libxrandr
		libxcb
		libxshmfence
		libxkbfile
		libxkbcommon
		udev
	];
	networking.firewall.allowedTCPPorts = [ 8081 19000 19001 8090 5173 8889 8189 ];
	networking.firewall.allowedUDPPorts = [ 8189 ]; # horus-33 dev WebRTC ICE (mediamtx)

	# services."open-lock" = {
	# 	          enable       = true;
	# 	          httpAddr     = ":8080";
	# 	          mqttPort     = 1883;
	# 	          pollInterval = "2s";
	# 	          manageBroker = false;
	# 	        };
	
	users.users.charlie.extraGroups = [ "video" "dialout" ];
		
	home-manager.users.charlie = {
			systemd.user.tmpfiles.rules = [
				"d %h/screenshots 0755 - - -"
			];

			programs.opencode = {
				enable = true;
				package = unstable.opencode;
				settings = {
					permission = {
						edit = "ask";
					};
					provider.nixllm = {
						npm = "@ai-sdk/openai-compatible";
						name = "nixllm (llama.cpp)";
						options.baseURL = "https://llm.acanavan.com/v1";
						models."Qwen3.8-27B-Q4_K_M.gguf" = { name = "Qwen3 27B"; };
					};
					provider."home-nixllm" = {
						npm = "@ai-sdk/openai-compatible";
						name = "nixllm (local)";
						options.baseURL = "http://nixllm:8080/v1";
						models."Qwen3.8-27B-Q4_K_M.gguf" = { name = "Local Qwen"; };
					};
					provider."home-nixllm-ip" = {
						npm = "@ai-sdk/openai-compatible";
						name = "nixllm (local IP)";
						options.baseURL = "http://192.168.2.149:8080/v1";
						models."Qwen3.8-27B-Q4_K_M.gguf" = { name = "Local Qwen (IP)"; };
					};
					provider."home-nixllm-a" = {
						npm = "@ai-sdk/openai-compatible";
						name = "nixllm (double A / GPU 0)";
						options.baseURL = "http://nixllm:8091/v1";
						models."Qwen3.8-27B-Q4_K_M.gguf" = { name = "Local Qwen (GPU A)"; };
					};
					provider."home-nixllm-b" = {
						npm = "@ai-sdk/openai-compatible";
						name = "nixllm (double B / GPU 1)";
						options.baseURL = "http://nixllm:8092/v1";
						models."Qwen3.8-27B-Q4_K_M.gguf" = { name = "Local Qwen (GPU B)"; };
					};
					provider."home-nixllm-ip-a" = {
						npm = "@ai-sdk/openai-compatible";
						name = "nixllm (double A / GPU 0, IP)";
						options.baseURL = "http://192.168.2.149:8091/v1";
						models."Qwen3.8-27B-Q4_K_M.gguf" = { name = "Local Qwen (IP A)"; };
					};
					provider."home-nixllm-ip-b" = {
						npm = "@ai-sdk/openai-compatible";
						name = "nixllm (double B / GPU 1, IP)";
						options.baseURL = "http://192.168.2.149:8092/v1";
						models."Qwen3.8-27B-Q4_K_M.gguf" = { name = "Local Qwen (IP B)"; };
					};
				};
			};
		};
			
	services.blueman.enable = true;
	# services.logind.lidSwitch = "sudo systemctl suspend";
	security.sudo.extraRules = [{
	  commands = [{
	    command = "/run/current-system/sw/bin/systemctl suspend";
	    options = [ "NOPASSWD" ];
	  }
	  {
	  	command = "/run/current-system/sw/bin/brightnessctl";
	  	options = [ "NOPASSWD" ];
	  }];
	  users = [ "charlie" ];
	}];
	
	stylix.enable = true;
	stylix.enableReleaseChecks = false;
	stylix.polarity = "dark";
	stylix.image = ./wall/w8.jpg;
	stylix.fonts.sansSerif = {
		package = pkgs.nerd-fonts.jetbrains-mono;
		name = "JetBrainsMono Nerd Font Mono";	
	};
	stylix.opacity.terminal = 0.8;
	stylix.targets.chromium.enable = true;
	stylix.targets.plymouth.enable = false;
	stylix.base16Scheme = "${pkgs.base16-schemes}/share/themes/hardhacker.yaml";

	# networking.firewall.allowedTCPPorts = [ ];
	programs.bash.interactiveShellInit = ''
	  tput rmam
	'';

	home-manager.users.charlie = {
		stylix.enableReleaseChecks = false;
		programs.fuzzel.enable = true;
		programs.swayimg.enable = true;
		programs.mpv.enable = true;
		services.hyprpaper.enable = true;
		services.mako = {
			enable = true;
			settings = {
				default-timeout = 4000;	
			};
		};
		services.hyprsunset.enable = true;

		home.file.".config/fastfetch/config.jsonc".text = ''
				{
					"modules": [
					 "Title",
					 "Separator",
					 "OS",
					 "Host",
					 "Kernel",
					 "Uptime",
					 "Packages",
					 "Shell",
					 "Display",
					 "WM",
					 "Terminal",
					 "CPU",
					 "GPU",
					 "Memory",
					 "Swap",
					 "Disk",
					 "LocalIP",
					 "Battery",
					 "Locale"
					]
				}
		'';
		programs.waybar = {
			enable = true;
			systemd = {
				enable = true;
				targets = [ "hyprland-session.target" ];
			};
			style = ''
				#custom-nix {
					font-size: 25px;
					padding: 1px 8px 1px 10px;
				}
				#tray {
					padding-right: 10px;
				}
				tooltip {
					opacity: 1;
				}
				* {
					transition: none;
				}
				#workspaces button {
				    padding: 0 8px;
				    border-bottom: 2px solid transparent;
				    border-radius: 0;
				}
				
				#workspaces button.active {
				    border-bottom: 2px solid;
				}
			'';
			settings = [{
				# spacing = 10;

				modules-left = [ "custom/nix" "clock" ];
				modules-center = [ "hyprland/workspaces" ];
				modules-right = [ "bluetooth" "pulseaudio" "battery" "tray" ];

				"hyprland/workspaces" = {
					format = "{icon}";
					persistent-workspaces = {
						"*" = 5;
					};
				};
				
				"clock" = {
					format = "{:%I:%M %p}";
					tooltip-format = "<tt>{calendar}</tt>";
					  calendar = {
					    mode = "month";
					    on-scroll = 1;
					    format = {
					      today = "<span color='#cf6a4c'><b>{}</b></span>";
					    };
					};
				};

				"custom/nix" = {
					format = "󱄅";
					tooltip = false;
				};

				"bluetooth" = {
				  on-click = "blueman-manager";
				  format = " 󰂯 {num_connections} ";
				  format-disabled = "󰂲";
				  format-off = "󰂲";
				  tooltip-format = "{controller_alias}\n{num_connections} connected";
				  tooltip-format-connected = "{device_enumerate}";
				  tooltip-format-enumerate-connected = "{device_alias}";
				};

				"battery" = {
				  format = " {icon} {capacity}% ";
				  format-charging =  " 󰂄 {capacity}% ";
				  format-icons = [ "󰁺" "󰁻" "󰁼" "󰁽" "󰁾" "󰁿" "󰂀" "󰂁" "󰂂" "󰁹" ];
				};

				"pulseaudio" = {
				  format = "{icon} {volume}%";
				  format-muted = "󰝟 muted";
				  format-icons = { default = [ "󰕿" "󰖀" "󰕾" ]; };
				  scroll-step = 5;
				};

				"tray" = {
				  spacing = 10;
				};
			}];	
		};
		stylix.targets.waybar = {
			enable = true;
		};

		systemd.user.services.waybar = {
			Unit.StartLimitIntervalSec = 0;
			Service = {
				Restart = lib.mkForce "always";
				RestartSec = 2;
			};
		};

		# programs.waybar.settings.mainBar.modules-left = [ "hyprland/workspaces" ];

		

		programs.kitty = {
			enable = true;
			settings = {
				confirm_os_window_close = 0;
				remember_window_size = "no";
				allow_remote_control = "yes";
				listen_on = "unix:/tmp/kitty-{kitty_pid}";
				# Plain-click links wait this long to rule out a double-click; we don't use double-click.
				# Too low (e.g. 0.05) and a normal press/release no longer counts as a click.
				click_interval = "0.2";
			};
			keybindings = {
				"ctrl+shift+left" = "no_op";
				"ctrl+shift+right" = "no_op";
				"ctrl+backspace" = "send_text all \\x17";
			};
			# Alt+click opens links on press, skipping the click_interval wait (also works inside TUIs).
			extraConfig = ''
				mouse_map alt+left press ungrabbed,grabbed mouse_click_url
			'';
		};
		
		systemd.user.services.sentry-mode = {
			Unit = {
				Description = "Sentry mode - inhibit idle lock/suspend and lid-switch suspend";
			};
			Service = {
				Type = "simple";
				ExecStart = "${pkgs.systemd}/bin/systemd-inhibit --what=sleep:handle-lid-switch --who=sentry-mode --why=Sentry-mode-active --mode=block ${pkgs.coreutils}/bin/sleep infinity";
			};
		};

		services.hypridle = {
			enable = true;
			settings = {
				general = {
					ignore_dbus_inhibit = true;
				};
				listener = [
					{
						timeout = 2000;
						on-timeout = "sentry-exec sudo systemctl suspend";
					}
					{
						timeout = 1800;
						on-timeout = "hyprlock";
					}
				];
			};
		};


		programs.hyprlock = {
			enable = true;
			settings = {
				general	= {
					ignore_empty_input = true;
				};


				input-field = lib.mkForce [{
					monitor = "";
					size = "300, 50";
					outline_thickness = 2;
					dots_size = 0.3;
					dots_spacing = 0.2;
					fade_on_empty = true;
					placeholder_text = "password";
					halign = "center";
					valign = "center";
				}];

				label = [
					{
						monitor = "";
						text = "$TIME";
						font_size = 64;
						halign = "center";
						valign = "top";
						position = "0, -100";
					}
					{
						monitor = "";
						position = "0, -200";
						text = "cmd[update:1000] date '+%A, %B %d'";
						font_size = 24;
						halign = "center";
						valign = "top";
						# position = "0, -100";
					}
				];

			};
		};

		programs.hyprlock.settings = {};

			stylix.targets.vscodium.enable = true;
			programs.vscodium.enable = true;

			stylix.targets.neovim.enable = true;
			programs.neovim.enable = true;

			programs.zed-editor = {
				enable = true;
				# go, yaml, and jsx/tsx (react) are bundled into Zed's core;
				# html is the only one of these that's a separate marketplace extension.
				extensions = [ "html" ];
				# theme is left to stylix (dark base16 twilight scheme, matches the rest of the desktop)
			};

			home.packages = [
				unstable.pi-coding-agent
				(pkgs.writeShellScriptBin "sentry-exec" ''
					if systemctl --user is-active --quiet sentry-mode.service; then
						exit 0
					fi
					exec "$@"
				'')
				(pkgs.writeShellScriptBin "sentry" ''
					case "$1" in
						on) systemctl --user start sentry-mode.service ;;
						off) systemctl --user stop sentry-mode.service ;;
						status) systemctl --user status sentry-mode.service --no-pager ;;
						*) echo "usage: sentry {on|off|status}"; exit 1 ;;
					esac
				'')
				(pkgs.writeShellScriptBin "kitty-cwd" ''
					set -euo pipefail
					pid=$(hyprctl activewindow -j | jq -r 'select(.class == "kitty") | .pid')
					if [ -z "''${pid:-}" ]; then
						exec kitty
					fi
					socket="unix:/tmp/kitty-$pid"
					cwd=$(kitty @ --to "$socket" ls 2>/dev/null \
						| jq -r '.[0].tabs[] | select(.is_focused) | .windows[] | select(.is_focused) | .cwd' \
						|| true)
					if [ -z "''${cwd:-}" ]; then
						exec kitty
					fi
					exec kitty --directory "$cwd"
				'')
				(pkgs.writeShellScriptBin "screenshot" ''
					set -euo pipefail
					dir="$HOME/screenshots"
					mkdir -p "$dir"

					adjectives=(happy sleepy fuzzy jolly snappy breezy sunny bouncy cozy peppy witty zippy mellow spunky cheery)
					animals=(doggy kitty otter panda ferret bunny moose gecko finch koala llama walrus hedgy narwhal puffin)

					slug="''${adjectives[RANDOM % ''${#adjectives[@]}]}-''${animals[RANDOM % ''${#animals[@]}]}"
					name="''${slug}-$(date +%Y%m%d_%H%M%S).png"
					path="$dir/$name"

					grimblast copysave area "$path"

					kitty --directory "$dir" -- bash -c '
						name="'"$name"'"
						trap ":" INT
						echo "screenshot saved: $name"
						echo
						echo "running: swayimg $name"
						echo
						swayimg "$name" || true
						trap - INT
						exec bash
					'
				'')
			];

		


		wayland.windowManager.hyprland = {
			enable = true;
			# Hyprland 0.57+ only reads Lua configs (hyprland.lua). Stylix writes its
			# colors into settings.config (hl.config); everything else is below.
			configType = "lua";
			# same nixpkgs package the system installs; keeps onChange auto-reload working.
			# portal stays with the NixOS programs.hyprland module.
			package = pkgs.hyprland;
			portalPackage = null;
			extraConfig = ''
				hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
				-- "HEADLESS-1,2560x1600,0x0,1"
				-- "HDMI-A-2,2560x1600,0x0,1"

				hl.env("XCURSOR_SIZE", "12")
				hl.env("WLR_NO_HARDWARE_CURSORS", "1")
				hl.env("XCURSOR_THEME", "Adwaita")

				hl.on("hyprland.start", function()
					hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
					hl.exec_cmd("hyprpaper")
					hl.exec_cmd("nm-applet --indicator")
					hl.exec_cmd("blueman-applet")
					hl.exec_cmd("hypridle > /tmp/hypridle.log 2>&1")
					hl.exec_cmd("hyprsunset")
					hl.exec_cmd("mako")
				end)

				hl.config({
					debug = { disable_logs = false },
					input = { accel_profile = "flat" },
					decoration = { rounding = 2 },
					-- border colors are managed by stylix
					general = { border_size = 2 },
					animations = { enabled = true },
				})

				-- "minimal-2" preset (HyDE animation collection), sped up from 6 to 3
				hl.curve("quart", { type = "bezier", points = { {0.25, 1}, {0.5, 1} } })
				hl.animation({ leaf = "windows",     enabled = true, speed = 3, bezier = "quart", style = "slide" })
				hl.animation({ leaf = "border",      enabled = true, speed = 3, bezier = "quart" })
				hl.animation({ leaf = "borderangle", enabled = true, speed = 3, bezier = "quart" })
				hl.animation({ leaf = "fade",        enabled = true, speed = 3, bezier = "quart" })
				hl.animation({ leaf = "workspaces",  enabled = true, speed = 3, bezier = "quart" })

				local mod = "ALT_R"
				local function exec(keys, cmd, opts) hl.bind(keys, hl.dsp.exec_cmd(cmd), opts) end

				exec(mod .. " + T", "kitty")
				exec(mod .. " + SHIFT + T", "kitty-cwd")
				exec(mod .. " + B", "brave")
				exec(mod .. " + SHIFT + B", "brave-origin")
				exec("CTRL + ALT + C", "wtype -M ctrl -k c -m ctrl")
				exec("CTRL + ALT + S", "screenshot")
				hl.bind(mod .. " + SHIFT + Q", hl.dsp.window.close())

				for key, dir in pairs({ H = "left", L = "right", K = "up", J = "down" }) do
					hl.bind(mod .. " + " .. key, hl.dsp.focus({ direction = dir }))
					hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = dir }))
				end

				for i, key in ipairs({ "A", "S", "D", "F", "G" }) do
					hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
					hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
				end

				hl.bind(mod .. " + Space", hl.dsp.window.float({ action = "toggle" }))
				hl.bind(mod .. " + Tab", hl.dsp.window.pin())
				hl.bind(mod .. " + Return", hl.dsp.window.fullscreen({ mode = "maximized" }))
				exec("ALT_L + SHIFT + L", "hyprlock")
				exec(mod .. " + R", "fuzzel")
				hl.bind(mod .. " + M", hl.dsp.window.cycle_next())
				hl.bind(mod .. " + N", hl.dsp.window.cycle_next({ next = false }))

				hl.bind(mod .. " + O", hl.dsp.window.resize({ x = -50, y = 0, relative = true }), { repeating = true })
				hl.bind(mod .. " + P", hl.dsp.window.resize({ x = 50, y = 0, relative = true }), { repeating = true })
				hl.bind(mod .. " + SHIFT + O", hl.dsp.window.resize({ x = 0, y = -50, relative = true }), { repeating = true })
				hl.bind(mod .. " + SHIFT + P", hl.dsp.window.resize({ x = 0, y = 50, relative = true }), { repeating = true })

				exec("XF86AudioRaiseVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+")
				exec("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
				exec("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
				exec("SHIFT + XF86AudioRaiseVolume", "brightnessctl set 5%+")
				exec("SHIFT + XF86AudioLowerVolume", "brightnessctl set 5%-")
				exec("SHIFT + XF86AudioMute", "pgrep hyprsunset && pkill hyprsunset || hyprsunset -t 2000")
				exec("CTRL + XF86AudioRaiseVolume", "t=$(cat /tmp/hyprsunset_temp 2>/dev/null || echo 6000); t=$((t+200)); [ $t -gt 20000 ] && t=20000; echo $t > /tmp/hyprsunset_temp; hyprctl hyprsunset temperature $t")
				exec("CTRL + XF86AudioLowerVolume", "t=$(cat /tmp/hyprsunset_temp 2>/dev/null || echo 6000); t=$((t-200)); [ $t -lt 1000 ] && t=1000; echo $t > /tmp/hyprsunset_temp; hyprctl hyprsunset temperature $t")

				exec("switch:on:Lid Switch", "hyprlock & sentry-exec sudo systemctl suspend", { locked = true })
			'';
		};
	};

	services.greetd = {
		enable = true;
		settings.default_session = {
			command = "${pkgs.hyprland}/bin/start-hyprland";
			user = "charlie";
		};
	};
	environment.sessionVariables.WAYLAND_DISPLAY = "wayland-1";

	programs.hyprland.enable = true;

	programs.bash.shellAliases = {
		sunset = "pkill hyprsunset; sleep 0.5 && setsid hyprsunset -t 2000 $1 & echo";
		daylight = "pkill hyprsunset; echo;";
		bup = "sudo brightnessctl set 10%+";
		bdown = "sudo brightnessctl set 10%-";
		mouseconnect = "mx-mouse-repair";
	};
}
