local key = require("barney.lib.keymap")

local M = {}

local namespace = vim.api.nvim_create_namespace("walkthrough")
local plan
local position
local note_window

local function send(text)
  vim.system({ vim.env.REX_BIN_DIR .. "/rex", "send", "--submit", "-b", plan.agent_block, text })
end

local function resolve_path(step, root)
  return step.file:sub(1, 1) == "/" and step.file or (root .. "/" .. step.file)
end

local function locate(step, lines)
  local nearest
  for number, line in ipairs(lines) do
    if
      vim.trim(line) == step.anchor
      and (not nearest or math.abs(number - step.first) < math.abs(nearest - step.first))
    then
      nearest = number
    end
  end
  return nearest
end

local function show_step()
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    vim.api.nvim_buf_clear_namespace(buffer, namespace, 0, -1)
  end
  local step = plan.steps[position]

  if vim.bo.buftype ~= "" then
    for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.bo[vim.api.nvim_win_get_buf(window)].buftype == "" then
        vim.api.nvim_set_current_win(window)
        break
      end
    end
  end
  if vim.bo.buftype ~= "" then
    vim.cmd("topleft vnew")
  end

  if note_window and vim.api.nvim_win_is_valid(note_window) then
    vim.api.nvim_win_close(note_window, true)
  end
  local note_buffer = vim.api.nvim_create_buf(false, true)
  vim.bo[note_buffer].bufhidden = "wipe"
  local lines = vim.split(step.note, "\n")
  table.insert(lines, 1, "")
  table.insert(lines, "")
  vim.api.nvim_buf_set_lines(note_buffer, 0, -1, false, lines)
  pcall(vim.treesitter.start, note_buffer, "markdown")
  local width = math.min(88, vim.o.columns - 6)
  note_window = vim.api.nvim_open_win(note_buffer, false, {
    relative = "editor",
    row = 0,
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = 1,
    style = "minimal",
    border = "rounded",
    focusable = false,
    title = string.format(" %d/%d  %s ", position, #plan.steps, step.title),
    footer = " <CR> understood  <BS> previous  <leader>e + n: not understood  q: question  x: stop ",
    footer_pos = "center",
  })
  vim.wo[note_window].wrap = true
  vim.wo[note_window].linebreak = true
  vim.wo[note_window].foldcolumn = "2"
  vim.wo[note_window].winhighlight = "FoldColumn:NormalFloat"
  local height = vim.api.nvim_win_text_height(note_window, {}).all

  if not step.file then
    vim.api.nvim_win_set_config(note_window, {
      relative = "editor",
      row = math.max(0, math.floor((vim.o.lines - height) / 2)),
      col = math.floor((vim.o.columns - width) / 2),
      height = height,
    })
    return
  end

  vim.cmd.edit(vim.fn.fnameescape(resolve_path(step, plan.root)))
  local count = vim.api.nvim_buf_line_count(0)
  local first = locate(step, vim.api.nvim_buf_get_lines(0, 0, -1, false)) or math.min(step.first, count)
  local last = math.min(first + step.last - step.first, count)
  vim.api.nvim_buf_set_extmark(0, namespace, first - 1, 0, {
    end_row = last,
    end_col = 0,
    hl_group = "Visual",
    hl_eol = true,
    strict = false,
  })
  pcall(vim.cmd, first .. "," .. last .. "foldopen!")

  height = math.min(height, math.floor(vim.api.nvim_win_get_height(0) / 2))
  local column = math.max(
    0,
    math.floor((vim.api.nvim_win_get_width(0) - vim.fn.getwininfo(vim.api.nvim_get_current_win())[1].textoff - width - 2) / 2)
  )
  if first > height + 2 then
    vim.fn.winrestview({ topline = first - height - 2, lnum = first, col = 0 })
    vim.api.nvim_win_set_config(note_window, {
      relative = "win",
      win = vim.api.nvim_get_current_win(),
      bufpos = { first - 1, 0 },
      anchor = "SW",
      row = 0,
      col = column,
      height = height,
    })
  else
    vim.fn.winrestview({ topline = 1, lnum = first, col = 0 })
    vim.api.nvim_win_set_config(note_window, {
      relative = "win",
      win = vim.api.nvim_get_current_win(),
      bufpos = { last - 1, 0 },
      anchor = "NW",
      row = 1,
      col = column,
      height = height,
    })
  end
end

local function stop(reason)
  send("walkthrough: " .. reason)
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    vim.api.nvim_buf_clear_namespace(buffer, namespace, 0, -1)
  end
  if note_window and vim.api.nvim_win_is_valid(note_window) then
    vim.api.nvim_win_close(note_window, true)
  end
  note_window = nil
  vim.keymap.del("n", "<CR>")
  vim.keymap.del("n", "<BS>")
  vim.keymap.del("n", "<leader>en")
  vim.keymap.del("n", "<leader>eq")
  vim.keymap.del("n", "<leader>ex")
  if plan.base then
    require("gitsigns").reset_base(true)
  end
  plan = nil
end

local function understood()
  if position == #plan.steps then
    stop("complete")
    return
  end
  position = position + 1
  show_step()
end

local function previous()
  if position > 1 then
    position = position - 1
    show_step()
  end
end

local function not_understood()
  send('walkthrough: step "' .. plan.steps[position].id .. '" not understood')
  vim.notify("Walkthrough: sent to the agent")
end

local function question()
  vim.ui.input({ prompt = "Question: " }, function(text)
    if text and text ~= "" then
      send('walkthrough: step "' .. plan.steps[position].id .. '" question: ' .. text)
      vim.notify("Walkthrough: sent to the agent")
    end
  end)
end

function M.load(path)
  local loaded = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  local unlocated = {}
  for _, step in ipairs(loaded.steps) do
    if step.file and not locate(step, vim.fn.readfile(resolve_path(step, loaded.root))) then
      table.insert(unlocated, step.id)
    end
  end
  if #unlocated > 0 then
    return "anchor not found in steps: " .. table.concat(unlocated, ", ")
  end
  vim.schedule(function()
    plan = loaded
    position = 1
    if plan.base then
      require("gitsigns").change_base(plan.base, true)
    end
    key.nmap("<CR>", understood, "walkthrough: understood")
    key.nmap("<BS>", previous, "walkthrough: previous step")
    key.nmap("<leader>en", not_understood, "walkthrough: [e]xplanation [n]ot understood")
    key.nmap("<leader>eq", question, "walkthrough: [e]xplanation [q]uestion")
    key.nmap("<leader>ex", function()
      stop('stopped at step "' .. plan.steps[position].id .. '"')
    end, "walkthrough: [e]xplanation e[x]it")
    show_step()
  end)
  return #loaded.steps
end

function M.insert_steps(path)
  local insertion = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  if not plan then
    return "no active walkthrough"
  end
  local unlocated = {}
  for _, step in ipairs(insertion.steps) do
    if step.file and not locate(step, vim.fn.readfile(resolve_path(step, plan.root))) then
      table.insert(unlocated, step.id)
    end
  end
  if #unlocated > 0 then
    return "anchor not found in steps: " .. table.concat(unlocated, ", ")
  end
  for index, step in ipairs(plan.steps) do
    if step.id == insertion.after then
      vim.schedule(function()
        for offset, inserted in ipairs(insertion.steps) do
          table.insert(plan.steps, index + offset, inserted)
        end
        position = index + 1
        show_step()
      end)
      return #insertion.steps
    end
  end
  return "unknown step: " .. insertion.after
end

if vim.env.REX_BLOCK and not vim.env.NVIM then
  local directory = vim.fn.stdpath("state") .. "/walkthrough"
  local socket = directory .. "/" .. vim.env.REX_BLOCK:gsub("^block:", "") .. ".sock"
  vim.fn.mkdir(directory, "p")
  vim.fn.delete(socket)
  vim.fn.serverstart(socket)
end

return M
