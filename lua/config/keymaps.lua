-- Mappings that don't belong to a plugin. Plugin mappings live in the
-- plugin's spec (`keys = ...`), so the plugin loads when they're pressed.
-- which-key group names are in lua/plugins/editor.lua.

local map = vim.keymap.set

-- vscode-neovim maps gq to VS Code's formatter. Keep it as Neovim's text
-- wrapping, as outside VS Code; `=` still formats with VS Code.
if require("config.platform").is_vscode then
  pcall(vim.keymap.del, { "n", "x" }, "gq")
  pcall(vim.keymap.del, "n", "gqq")
end

-- Comments (built in since Neovim 0.10)
map("n", ";", "gcc", { remap = true, desc = "Toggle comment" })
map("x", ";", "gc", { remap = true, desc = "Toggle comment" })

-- Move by display line when a line wraps, unless given a count
-- https://www.reddit.com/r/vim/comments/2k4cbr/comment/clhv03p
map("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true })
map("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true })

-- Delete the previous word, as in most editors. For terminals that send
-- Ctrl+Backspace as its own key (e.g. Windows Terminal).
map({ "i", "c" }, "<C-BS>", "<C-w>", { desc = "Delete word" })

-- Windows
map("n", "<C-h>", "<C-w>h", { desc = "Go Left" })
map("n", "<C-l>", "<C-w>l", { desc = "Go Right" })
map("n", "<C-j>", "<C-w>j", { desc = "Go Down" })
map("n", "<C-k>", "<C-w>k", { desc = "Go Up" })
map("n", "<leader>wh", "<cmd>vsplit<cr>", { desc = "Split Horizontal" })
map("n", "<leader>wv", "<cmd>split<cr>", { desc = "Split Vertical" })
map("n", "<leader>wd", '<cmd>w|%bdelete|edit #|normal`"<cr>', { desc = "Kill all other buffers" })

-- Tab width for this buffer, for files that mix tabs and spaces. vim-sleuth
-- (or .editorconfig) sets it on open; this overrides it. A count sets it
-- directly (`8<leader><Tab>`), otherwise it asks.
map("n", "<leader><Tab>", function()
  local function set(width)
    local bo = vim.bo
    -- The indent size follows the tab width, unless the file indents by a
    -- different amount (e.g. tabs of 8 with indents of 4)
    if bo.shiftwidth == bo.tabstop or bo.shiftwidth == 0 then
      bo.shiftwidth = 0 -- use tabstop
    end
    bo.tabstop = width
    bo.softtabstop = -1 -- backspace removes one indent
    vim.notify(("Tab width %d, indent %d"):format(width, vim.fn.shiftwidth()))
  end
  if vim.v.count > 0 then
    return set(vim.v.count)
  end
  vim.ui.select({ 2, 4, 8 }, {
    prompt = "Tab width (now " .. vim.bo.tabstop .. ")",
    format_item = tostring,
  }, function(width)
    if width then
      set(width)
    end
  end)
end, { desc = "Tab width" })

-- Plugin manager
map("n", "<leader>oL", "<cmd>Lazy<cr>", { desc = "Plugins (lazy.nvim)" })

-- Diagnostics
map("n", "J", vim.diagnostic.open_float, { desc = "Diagnostic hover" })

-- Spell checking
map("n", "<leader>zg", "zg", { desc = "Good word" })
map("n", "<leader>zG", "zw", { desc = "Bad word" })
map("n", "<leader>zl", "]s", { desc = "Next issue" })
map("n", "<leader>zh", "[s", { desc = "Prev issue" })
map("n", "<leader>zz", function()
  vim.opt.spell = not vim.opt.spell:get()
end, { desc = "Toggle" })

-- Note checkboxes
map("n", "<leader>nc", "gg/incomplete<cr>Daunchecked<esc>", { desc = "Complete Note" })
map("n", "<leader>nC", "gg/unchecked<cr>2x", { desc = "Check Note" })
