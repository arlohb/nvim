local platform = require("config.platform")

--- The terminal's shell on Windows: Git Bash, or PowerShell without it.
--- Elsewhere nil, meaning vim.o.shell.
---@return string|string[]?
local function terminal_shell()
  if not platform.is_windows then
    return nil
  end
  local bash = platform.git_bash()
  if bash then
    return { bash, "-i", "-l" }
  end
  return platform.has("pwsh") and "pwsh" or "powershell"
end

--- Toggle a terminal. `count` tells terminals apart, so the float and the
--- side pane are separate shells.
---@param count integer
---@param position "float"|"right"
local function terminal(count, position)
  return function()
    Snacks.terminal.toggle(nil, {
      count = count,
      win = { position = position },
      -- Stops Git Bash's login profile changing to the home directory
      env = platform.is_windows and { CHERE_INVOKING = "1" } or nil,
    })
  end
end

---@type LazySpec
return {
  -- Shows pending mappings
  {
    "folke/which-key.nvim",
    vscode = true,
    event = "VeryLazy",
    opts = {
      win = { wo = { winblend = 0 } },
      spec = {
        { "<leader>c", group = "+code" },
        { "<leader>d", group = "+debug" },
        { "<leader>f", group = "+file" },
        { "<leader>g", group = "+git" },
        { "<leader>n", group = "+notes" },
        { "<leader>o", group = "+open" },
        { "<leader>s", group = "+search" },
        { "<leader>w", group = "+window" },
        { "<leader>z", group = "+spellcheck" },
      },
    },
  },

  -- Better word movements
  {
    "chrisgrieser/nvim-spider",
    vscode = true,
    opts = { skipInsignificantPunctuation = false },
    keys = vim.tbl_map(function(motion)
      return {
        motion,
        function()
          require("spider").motion(motion)
        end,
        mode = { "n", "o", "x" },
        desc = "Spider-" .. motion,
      }
    end, { "w", "e", "b", "ge" }),
  },

  -- Jump anywhere on screen
  {
    "folke/flash.nvim",
    vscode = true,
    -- Loaded at startup rather than on the first `s`, because it also takes
    -- over f/F/t/T (pressing f again goes to the next match)
    event = "VeryLazy",
    opts = {},
    -- stylua: ignore
    keys = {
      { "s", function() require("flash").jump() end, mode = { "n", "o", "x" }, desc = "Flash" },
      { "S", function() require("flash").treesitter() end, mode = { "n", "o", "x" }, desc = "Flash Treesitter" },
      { "r", function() require("flash").remote() end, mode = "o", desc = "Remote Flash" },
      { "R", function() require("flash").treesitter_search() end, mode = { "o", "x" }, desc = "Treesitter Search" },
    },
  },

  -- Autopair brackets and other stuff
  {
    "windwp/nvim-autopairs",
    vscode = true,
    event = "InsertEnter",
    config = function()
      local npairs = require("nvim-autopairs")
      local Rule = require("nvim-autopairs.rule")
      local cond = require("nvim-autopairs.conds")

      npairs.setup({})
      npairs.add_rule(Rule("<", ">"):with_move(cond.move_right):with_pair(cond.not_before_regex(" ")))
    end,
  },

  -- Surround selections
  { "kylechui/nvim-surround", vscode = true, event = "VeryLazy", opts = {} },

  -- Detect indentation, and read editorconfig
  { "tpope/vim-sleuth", vscode = true },

  -- Highlight TODO, FIXME, NOTE etc. comments
  {
    "folke/todo-comments.nvim",
    event = { "BufReadPost", "BufNewFile" },
    cmd = { "TodoTelescope" },
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>st", "<cmd>TodoTelescope<cr>", desc = "TODOs" },
      {
        "]t",
        function()
          require("todo-comments").jump_next()
        end,
        desc = "Next TODO",
      },
      {
        "[t",
        function()
          require("todo-comments").jump_prev()
        end,
        desc = "Previous TODO",
      },
    },
    opts = {},
  },

  -- snacks.nvim's base spec is in ui.lua
  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>ot", terminal(1, "float"), desc = "Terminal Float" },
      { "<leader>oT", terminal(2, "right"), desc = "Terminal Bar" },
    },
    ---@type snacks.Config
    opts = {
      -- Smooth scrolling, slower than snacks' default (200ms, linear)
      scroll = {
        enabled = true,
        animate = {
          duration = { step = 10, total = 600 },
          easing = "outQuad",
        },
        -- Used when scrolling again within `delay` ms, e.g. holding <C-d>
        animate_repeat = {
          delay = 100,
          duration = { step = 5, total = 100 },
          easing = "outQuad",
        },
      },
      -- A terminal that can be floating or a side pane
      terminal = {
        shell = terminal_shell(),
        win = {
          border = "rounded",
          keys = {
            -- Single <Esc> hides the window; a second <Esc> within 200ms
            -- sends an <Esc> through to the program instead. snacks forces
            -- nowait on its window maps, so 'timeoutlen' can't tell the two
            -- apart. A per-mapping timer does, like snacks' own term_normal.
            term_normal = false,
            hide = {
              "<Esc>",
              function(self)
                self.esc_timer = self.esc_timer or (vim.uv or vim.loop).new_timer()
                if self.esc_timer:is_active() then
                  self.esc_timer:stop()
                  return "<Esc>"
                end
                self.esc_timer:start(200, 0, vim.schedule_wrap(function()
                  self:hide()
                end))
              end,
              mode = "t",
              expr = true,
              desc = "Quit Terminal (double <Esc> to send <Esc>)",
            },
          },
        },
      },
    },
  },

  -- Loads each project's .envrc, which is where LSP servers come from on Nix.
  -- direnv doesn't run natively on Windows.
  {
    "direnv/direnv.vim",
    cond = not platform.is_vscode and platform.has("direnv"),
    init = function()
      vim.g.direnv_silent_load = 1

      -- Ignore the first load (at startup), and only notify on the second
      local loads = 0
      vim.api.nvim_create_autocmd("User", {
        group = vim.api.nvim_create_augroup("config.direnv", {}),
        pattern = "DirenvLoaded",
        callback = function()
          if loads == 1 then
            vim.notify("Direnv loaded")
          end
          loads = loads + 1
        end,
      })
    end,
  },
}
