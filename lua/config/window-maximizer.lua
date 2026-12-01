
-- ============================================================
-- Window maximizer
-- ============================================================
--
-- Maximize the current normal or terminal window and restore
-- its previous layout when toggled again.
--
-- ============================================================

local api = vim.api
local M = {}

-- Store maximization state independently for each tabpage.
M.states = {}

-- ============================================================
-- Window validation
-- ============================================================

local function is_supported_window(win)
  if not api.nvim_win_is_valid(win) then
    return false
  end

  local config = api.nvim_win_get_config(win)

  -- Exclude floating and external windows.
  if config.relative ~= "" or config.external then
    return false
  end

  local buf = api.nvim_win_get_buf(win)
  local buftype = vim.bo[buf].buftype

  -- Support normal buffers and terminal buffers.
  return buftype == "" or buftype == "terminal"
end

-- ============================================================
-- Restore window layout
-- ============================================================

local function restore(tab)
  local state = M.states[tab]

  if not state then
    return
  end

  M.states[tab] = nil

  local ok, err = pcall(vim.cmd, state.restore_cmd)

  if not ok then
    vim.notify(
      "Unable to restore window layout: " .. tostring(err),
      vim.log.levels.ERROR
    )
  end
end

-- ============================================================
-- Toggle maximization
-- ============================================================

function M.toggle()
  local tab = api.nvim_get_current_tabpage()
  local win = api.nvim_get_current_win()
  local state = M.states[tab]

  if not is_supported_window(win) then
    vim.notify(
      "Window maximization is only available for normal and terminal windows.",
      vim.log.levels.WARN
    )
    return
  end

  -- Restore the current maximized window when toggling it again.
  if state and state.win == win then
    restore(tab)
    return
  end

  -- Restore the previously maximized window before switching targets.
  if state then
    restore(tab)

    if not api.nvim_win_is_valid(win) then
      return
    end

    api.nvim_set_current_win(win)
  end

  -- Capture the layout before changing the window dimensions.
  local restore_cmd = vim.fn.winrestcmd()

  local ok, err = pcall(function()
    vim.cmd("wincmd |")
    vim.cmd("wincmd _")
  end)

  if not ok then
    -- Attempt to roll back any partial layout changes.
    local rollback_ok, rollback_err = pcall(vim.cmd, restore_cmd)

    local message = "Unable to maximize window: " .. tostring(err)

    if not rollback_ok then
      message = message
        .. "\nUnable to restore the previous layout: "
        .. tostring(rollback_err)
    end

    vim.notify(message, vim.log.levels.ERROR)
    return
  end

  M.states[tab] = {
    win = win,
    restore_cmd = restore_cmd,
  }
end

return M
