local utils = {}

-- expand or minimize current buffer in "actual" direction
-- this is useful as mapping ":resize 2" stand-alone might otherwise not be in the right direction if mapped to ctrl-leftarrow or something related
-- use like this
--
-- vim.api.nvim_set_keymap("n", [[<A-Left>]], "<cmd>lua require('utils').resize(true, -2)<CR>", {silent=true, noremap=true})
-- vim.api.nvim_set_keymap("n", [[<A-Right>]], "<cmd>lua require('utils').resize(true, 2)<CR>", {silent=true, noremap=true})
-- vim.api.nvim_set_keymap("n", [[<A-Up>]], "<cmd>lua require('utils').resize(false, -2)<CR>", {silent=true, noremap=true})
-- vim.api.nvim_set_keymap("n", [[<A-Down>]], "<cmd>lua require('utils').resize(false, 2)<CR>", {silent=true, noremap=true})

utils.resize = function(vertical, margin)
  local cur_win = vim.api.nvim_get_current_win()
  -- go (possibly) right
  vim.cmd(string.format("wincmd %s", vertical and "l" or "j"))
  local new_win = vim.api.nvim_get_current_win()

  -- determine direction cond on increase and existing right-hand buffer
  local not_last = not (cur_win == new_win)
  local sign = margin > 0
  -- go to previous window if required otherwise flip sign
  if not_last == true then
    vim.cmd [[wincmd p]]
  else
    sign = not sign
  end

  sign = sign and "+" or "-"
  local dir = vertical and "vertical " or ""
  local cmd = dir .. "resize " .. sign .. math.abs(margin) .. "<CR>"
  vim.cmd(cmd)
end

function utils.so_input()
  local buf = vim.api.nvim_get_current_buf()
  file_type = vim.api.nvim_buf_get_option(buf, "filetype")
  vim.ui.input(
    {prompt = "StackOverflow input: ", default = file_type .. " "},
    function(input)
      local cmd = ""
      if input == "" or not input then
        return
      elseif input == "h" then
        cmd = "-h"
      else
        cmd = input
      end
      vim.cmd(":FloatermNew " .. "so --no-lucky " .. cmd)
    end
  )
end

-- Open a file from lazygit (running in floaterm) in this Neovim.
-- Called from lazygit's os.edit via:
--   nvim --server "$NVIM" --remote-expr "v:lua.require'utils'.lazygit_edit(\"file\", line)"
-- Deferred so lazygit and floaterm can close first; then focuses the previous
-- regular window (not floating, not nvim-tree/sidekick etc.) and edits the file there.
function utils.lazygit_edit(path, line)
  vim.defer_fn(function()
    local function is_regular(win)
      return vim.api.nvim_win_is_valid(win)
        and vim.api.nvim_win_get_config(win).relative == ""
        and vim.bo[vim.api.nvim_win_get_buf(win)].buftype == ""
    end
    local target = vim.fn.win_getid(vim.fn.winnr("#"))
    if not is_regular(target) then
      target = nil
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if is_regular(win) then
          target = win
          break
        end
      end
    end
    if target then
      vim.api.nvim_set_current_win(target)
    end
    vim.cmd.stopinsert()
    vim.cmd.edit(vim.fn.fnameescape(path))
    if line and line > 0 then
      vim.api.nvim_win_set_cursor(0, {math.min(line, vim.api.nvim_buf_line_count(0)), 0})
    end
  end, 150)
  return ""
end

return utils
