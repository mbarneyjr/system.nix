local mod = "SUPER"

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
	general = {
		gaps_in = 4,
		gaps_out = 8,
	},
	decoration = {
		blur = {
			enabled = true,
			size = 16,
			noise = 0,
			passes = 3,
		},
	},
	misc = {
		disable_splash_rendering = true,
	},
	input = {
		kb_options = "caps:escape",
		repeat_delay = 150,
		repeat_rate = 66,
		sensitivity = -0.3,
		scroll_factor = 0.5,
		follow_mouse = 2,
		float_switch_override_focus = 0,
		touchpad = {
			natural_scroll = true,
			tap_to_click = true,
			disable_while_typing = true,
			scroll_factor = 0.5,
		},
	},
})

hl.layer_rule({ match = { namespace = "quickshell:bar" }, blur = true, xray = true })
hl.layer_rule({ match = { namespace = "quickshell:launcher" }, blur = true })
hl.layer_rule({ match = { namespace = "quickshell:popup" }, blur = true })

hl.window_rule({ match = { class = "helium" }, workspace = "2" })
hl.window_rule({ match = { class = "com.mitchellh.ghostty" }, workspace = "3" })
hl.window_rule({
	match = { title = "GifBar" },
	float = true,
	pin = true,
	border_size = 0,
	rounding = 0,
	no_shadow = true,
})

hl.animation({ leaf = "windows", enabled = false })
hl.animation({ leaf = "fadeIn", enabled = false })
hl.animation({ leaf = "fadeOut", enabled = false })
hl.animation({ leaf = "layers", enabled = true, speed = 2, bezier = "default" })
hl.animation({ leaf = "fadeLayers", enabled = true, speed = 2, bezier = "default" })
hl.animation({ leaf = "fadePopups", enabled = true, speed = 2, bezier = "default" })

hl.bind(mod .. " + RETURN", hl.dsp.exec_cmd("ghostty"))
hl.bind("CTRL + ALT + Q", hl.dsp.exec_cmd("qs ipc call lock lock"))
hl.bind("Alt_R", hl.dsp.global("anomaly.hex:dictation"), { ignore_mods = true })
hl.bind(mod .. " + SPACE",hl.dsp.exec_cmd("qs ipc call launcher toggle"))
hl.bind(mod .. " + B", hl.dsp.exec_cmd("helium"))
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + Q", hl.dsp.exit())

hl.bind(mod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + J", hl.dsp.focus({ direction = "down" }))

hl.bind(mod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))
hl.bind(mod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))
hl.bind(mod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))
hl.bind(mod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))

hl.bind(mod .. " + SHIFT + minus", hl.dsp.window.resize({ x = -50, y = -50, relative = true }), { repeating = true })
hl.bind(mod .. " + SHIFT + equal", hl.dsp.window.resize({ x = 50, y = 50, relative = true }), { repeating = true })

hl.bind(mod .. " + CTRL + H", hl.dsp.workspace.move({ monitor = "left" }))
hl.bind(mod .. " + CTRL + L", hl.dsp.workspace.move({ monitor = "right" }))
hl.bind(mod .. " + CTRL + K", hl.dsp.workspace.move({ monitor = "up" }))
hl.bind(mod .. " + CTRL + J", hl.dsp.workspace.move({ monitor = "down" }))

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+; qs ipc call osd volume"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-; qs ipc call osd volume"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle; qs ipc call osd volume"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle; qs ipc call osd microphone"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("qs ipc call osd brightness $(brightnessctl --machine-readable --class=backlight set 5%+ | cut -d, -f4 | tr -d %)"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("qs ipc call osd brightness $(brightnessctl --machine-readable --class=backlight --min-value=1 set 5%- | cut -d, -f4 | tr -d %)"), { locked = true, repeating = true })
hl.bind("XF86KbdBrightnessUp", hl.dsp.exec_cmd("qs ipc call osd keyboard $(brightnessctl --machine-readable --device='*kbd_backlight' set 10%+ | cut -d, -f4 | tr -d %)"), { locked = true, repeating = true })
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd("qs ipc call osd keyboard $(brightnessctl --machine-readable --device='*kbd_backlight' set 10%- | cut -d, -f4 | tr -d %)"), { locked = true, repeating = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86AudioStop", hl.dsp.exec_cmd("playerctl stop"), { locked = true })

hl.bind(
	mod .. " + SHIFT + D",
	hl.dsp.exec_cmd(
		[[if [ "$(dconf read /org/gnome/desktop/interface/color-scheme)" = "'prefer-dark'" ]; then dconf write /org/gnome/desktop/interface/color-scheme "'prefer-light'"; else dconf write /org/gnome/desktop/interface/color-scheme "'prefer-dark'"; fi]]
	)
)

for i = 1, 9 do
	hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = i }))
	hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

local MAX_ZOOM = 8
local MIN_ZOOM = 1
---@param offset number
---@return nil
local function zoom(offset)
	local current = hl.get_config("cursor.zoom_factor")
	current = current + offset
	current = math.max(MIN_ZOOM, math.min(MAX_ZOOM, current))
	hl.config({ cursor = { zoom_factor = current } })
end
hl.bind("SUPER + equal", function()
	zoom(0.5)
end, { repeating = true })
hl.bind("SUPER + minus", function()
	zoom(-0.5)
end, { repeating = true })

pcall(dofile, (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr/hyprmoncfg-monitors.lua")
