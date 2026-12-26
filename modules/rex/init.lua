rex.bind("ctrl+b>v", "pane.split", { direction = "right" })
rex.bind("ctrl+b>s", "pane.split", { direction = "down" })
rex.bind("ctrl+b>f", "pane.zoom")
rex.bind("ctrl+b>[", "pane.copy_mode.enter")
local function float_command(name, title, command)
	rex.action({
		name = name,
		title = title,
		run = function(ctx)
			rex.session.new_layer({
				session_id = ctx.session_id,
				bounds = { 0.2, 0.2, 0.6, 0.6 },
				focus = true,
				layout = rex.layout.block({
					flavor = "com.superlogical.terminal.shell",
					options = { command = { command } },
				}),
			})
		end,
	})
end

rex.action({
	name = "sessionizer",
	title = "Project Sessions",
	args = { dir = "string?" },
	run = function(ctx, args)
		local labels = {}
		local dir = args.dir
		if dir == nil then
			local home = os.getenv("HOME")
			local listing = rex.exec({
				"/bin/sh",
				"-c",
				'printf "%s\\n" "$HOME/system.nix"; find ~/dev/temp ~/dev/personal ~/dev/work/*/* -mindepth 1 -maxdepth 1 -type d 2>/dev/null',
			})
			local items = {}
			for listed in listing.stdout:gmatch("[^\n]+") do
				labels[listed] = listed == home .. "/system.nix" and "~/system.nix" or listed:match("([^/]+/[^/]+)$")
				table.insert(
					items,
					{ id = listed, title = labels[listed], subtitle = "~" .. listed:sub(#home + 1), icon = "folder" }
				)
			end
			dir = rex.ui.pick({ title = "Project Sessions", placeholder = "Filter projects", items = items })
			if dir == nil then
				return
			end
		end
		local label = labels[dir] or dir:match("([^/]+/[^/]+)$")

		for _, session in ipairs(rex.call("session.list").sessions or {}) do
			if session.label == label then
				rex.client.queue("session.select", { session_id = session.session_id })
				return
			end
		end

		local session, err = rex.call("session.create", {
			label = label,
			initial_windows = {
				{ layout = rex.layout.block({ flavor = "com.superlogical.terminal.shell", options = { cwd = dir } }) },
			},
		})
		if session == nil then
			error(err, 0)
		end
		rex.client.queue("session.select", { session_id = session.session_id })
	end,
})

float_command("switch_session", "Switch Session", REX_SWITCH_SESSION)
rex.action({
	name = "new_project",
	title = "New Project Session",
	run = function()
		local input =
			rex.ui.input({ title = "Project directory", placeholder = "work/<company>/…, personal/…, or temp/…" })
		if input == nil then
			return
		end
		if not (input:match("^work") or input:match("^personal") or input:match("^temp")) then
			error("project directory must start with work, personal, or temp", 0)
		end
		local project_dir = os.getenv("HOME") .. "/dev/" .. input
		rex.exec({ "mkdir", "-p", project_dir })

		local git_url = rex.ui.input({ title = "Git remote URL", placeholder = "Leave empty to skip" })
		if git_url == nil then
			return
		end
		if git_url ~= "" then
			local clone = rex.exec({ "git", "clone", git_url, project_dir }, {
				env = { GIT_TERMINAL_PROMPT = "0", GIT_SSH_COMMAND = "ssh -o BatchMode=yes" },
				timeout = 600,
			})
			if not clone.ok then
				error(clone.stderr, 0)
			end
		end

		rex.invoke("sessionizer", { dir = project_dir })
	end,
})

rex.action({
	name = "fork_agent_session",
	title = "Fork Agent Session",
	run = function(ctx)
		local resume, err = rex.block.call("com.superlogical.terminal", "program_resume_records", {
			session_id = ctx.session_id,
			block_id = ctx.block_id,
		})
		if resume == nil then
			error(err, 0)
		end
		for _, record in ipairs(resume.records or {}) do
			if record.chosen and record.program == "claude" then
				table.insert(record.command, "--fork-session")
				local split, split_err = rex.call("session.new_split", {
					session_id = ctx.session_id,
					anchor_id = ctx.block_id,
					direction = "horizontal",
					side = "after",
					focus = true,
					layout = rex.layout.block({
						flavor = "com.superlogical.terminal.shell",
						label = "fork",
						options = { command = record.command, cwd = record.cwd },
					}),
				})
				if split == nil then
					error(split_err, 0)
				end
				return
			end
		end
		error("no agent session in this pane", 0)
	end,
})

local function perform_client_action(ctx, action, args)
	local performed, err = rex.client.perform({
		session_id = ctx.session_id,
		block_id = ctx.block_id,
		action = action,
		args = args,
	})
	if performed == nil then
		error(err, 0)
	end
end

rex.action({
	name = "open_reference",
	title = "Open Reference Under Copy Mode Cursor",
	run = function(ctx)
		local utf8_locale = { LC_ALL = "en_US.UTF-8" }
		local clipboard = rex.exec(CLIPBOARD_READ, { env = utf8_locale })
		perform_client_action(ctx, "pane.copy_mode.move", { to = "right" })
		perform_client_action(ctx, "pane.copy_mode.move", { to = "big_word_backward" })
		perform_client_action(ctx, "pane.copy_mode.move", { to = "big_word_end", select = true })
		perform_client_action(ctx, "pane.copy_mode.yank")
		local word = rex.exec(CLIPBOARD_READ, { env = utf8_locale }).stdout
		rex.exec(CLIPBOARD_WRITE, { stdin = clipboard.stdout, env = utf8_locale })

		local reference = word:gsub("^%a+%(", ""):gsub("^[%s%(%[{<\"'`]+", ""):gsub("[%s%)%]}>\"'`,;:%.!?]+$", "")
		if reference == "" then
			error("no reference under the cursor", 0)
		end
		if reference:match("^https?://") then
			rex.client.queue("client.url.open", { url = reference })
			return
		end

		local process, process_err = rex.block.call("com.superlogical.terminal", "process", {
			session_id = ctx.session_id,
			block_id = ctx.block_id,
		})
		if process == nil then
			error(process_err, 0)
		end
		local cwd = process.foreground and process.foreground.cwd or os.getenv("HOME")
		local path, line, column = reference:match("^([^:]+):(%d+):?(%d*)")
		path = (path or reference):gsub("^~/", os.getenv("HOME") .. "/")
		if path:sub(1, 1) ~= "/" then
			path = cwd .. "/" .. path
		end
		local file = io.open(path, "r")
		if file == nil then
			error("no such file: " .. path, 0)
		end
		file:close()
		local cursor = line and ("cursor(%d, %d)"):format(line, tonumber(column) or 1)

		local listing, listing_err = rex.session.list_blocks({ session_id = ctx.session_id })
		if listing == nil then
			error(listing_err, 0)
		end
		local source_window_id
		for _, block in ipairs(listing.blocks) do
			if block.block_id == ctx.block_id then
				source_window_id = block.window_id
			end
		end
		local candidates = {}
		for _, block in ipairs(listing.blocks) do
			if block.window_id == source_window_id then
				table.insert(candidates, 1, block)
			elseif block.window_id then
				table.insert(candidates, block)
			end
		end
		for _, block in ipairs(candidates) do
			local socket = ("%s/.local/state/nvim/rex/%s.sock"):format(os.getenv("HOME"), (block.block_id:gsub("^block:", "")))
			local opened = rex.exec({ NVIM, "--server", socket, "--remote-expr", "1" }, { timeout = 2 })
			if opened and opened.ok then
				opened = rex.exec({ NVIM, "--server", socket, "--remote", path }, { timeout = 5 })
				if not opened.ok then
					error(opened.stderr, 0)
				end
				if cursor then
					rex.exec({ NVIM, "--server", socket, "--remote-expr", cursor }, { timeout = 5 })
				end
				local focused, focus_err = rex.session.focus_block({
					session_id = ctx.session_id,
					block_id = block.block_id,
				})
				if focused == nil then
					error(focus_err, 0)
				end
				perform_client_action(
					ctx,
					"session.select",
					{ session_id = ctx.session_id, window_id = block.window_id }
				)
				rex.client.perform({ session_id = ctx.session_id, action = "client.mode.exit_all" })
				return
			end
		end

		local command = { "nvim", path }
		if cursor then
			command = { "nvim", "+call " .. cursor, path }
		end
		local split, split_err = rex.session.new_split({
			session_id = ctx.session_id,
			anchor_id = ctx.block_id,
			direction = "horizontal",
			side = "after",
			focus = true,
			layout = rex.layout.block({
				flavor = "com.superlogical.terminal.shell",
				options = { command = command, cwd = cwd },
			}),
		})
		if split == nil then
			error(split_err, 0)
		end
		rex.client.perform({ session_id = ctx.session_id, action = "client.mode.exit_all" })
	end,
})

rex.bind("ctrl+b>b", "fork_agent_session")
rex.bind("copy/g>x", "open_reference")
rex.bind("copy/g>g", "pane.copy_mode.move", { to = "history_top" })
rex.bind("ctrl+f", "sessionizer")
rex.bind("ctrl+;", "switch_session")
rex.bind("ctrl+shift+;", "switch_session")
rex.bind("ctrl+shift+f", "new_project")

rex.bind("ctrl+b>ctrl+l", "pane.resize", { direction = "right" })
rex.bind("ctrl+b>ctrl+h", "pane.resize", { direction = "left" })
rex.bind("ctrl+b>ctrl+j", "pane.balance")
rex.bind("ctrl+b>ctrl+k", "pane.balance")

rex.mode("resize", { exclusive = true })
rex.bind("ctrl+b>r", "client.mode.enter", { name = "resize" })
rex.bind("resize/h", "pane.resize", { direction = "left" })
rex.bind("resize/j", "pane.resize", { direction = "down" })
rex.bind("resize/k", "pane.resize", { direction = "up" })
rex.bind("resize/l", "pane.resize", { direction = "right" })
rex.bind("resize/shift+h", "pane.resize", { direction = "left", amount = 15 })
rex.bind("resize/shift+j", "pane.resize", { direction = "down", amount = 15 })
rex.bind("resize/shift+k", "pane.resize", { direction = "up", amount = 15 })
rex.bind("resize/shift+l", "pane.resize", { direction = "right", amount = 15 })
rex.bind("resize/=", "pane.balance")

rex.mode("prompt", { exclusive = true })
rex.bind("ctrl+b>p", "client.mode.enter", { name = "prompt" })
rex.bind("prompt/j", "client.prompt.next")
rex.bind("prompt/k", "client.prompt.previous")

rex.bind("ctrl+shift+h", "client.tab.previous")
rex.bind("ctrl+shift+l", "client.tab.next")
rex.bind("ctrl+shift+n", "client.tab.new")
rex.bind("ctrl+shift+/", "client.tab_style.toggle")
rex.bind("ctrl+shift+j", "session.next")
rex.bind("ctrl+shift+k", "session.previous")

require("navigator").setup()
