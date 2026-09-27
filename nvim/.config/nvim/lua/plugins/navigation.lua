return {
  -- 1. Telescope
  {
    'nvim-telescope/telescope.nvim',
    lazy = true,
    dependencies = {
      { 'nvim-lua/plenary.nvim' },
      { 'nvim-tree/nvim-web-devicons' },
      { 'folke/trouble.nvim' },
    },
    cmd = "Telescope",
    keys = {
      -- 1. GLOBAL SEARCH (Files)
      {
        "sf",
        function()
          local taskbus = require("core.taskbus")
          local root = taskbus.get("search_root")
          local search_root = (root ~= "") and root or vim.fn.getcwd()
          require("telescope.builtin").find_files({ cwd = search_root, hidden = true })
        end,
        desc = "Search Files (Fast)"
      },
      {
        "<leader>sf",
        function()
          local taskbus = require("core.taskbus")
          local root = taskbus.get("search_root")
          local search_root = (root ~= "") and root or vim.fn.getcwd()
          require("telescope.builtin").find_files({ cwd = search_root, hidden = true })
        end,
        desc = "Search Files (Leader)"
      },

      -- 2. PROJECT GREP
      {
        "sg",
        function()
          local taskbus = require("core.taskbus")
          local root = taskbus.get("search_root")
          local search_root = (root ~= "") and root or vim.fn.getcwd()
          require("telescope.builtin").live_grep({ cwd = search_root })
        end,
        desc = "Grep Project (Fast)"
      },
      {
        "<leader>sg",
        function()
          local taskbus = require("core.taskbus")
          local root = taskbus.get("search_root")
          local search_root = (root ~= "") and root or vim.fn.getcwd()
          require("telescope.builtin").live_grep({ cwd = search_root })
        end,
        desc = "Grep Project (Leader)"
      },

      -- 3. SYMBOLS (Treesitter)
      {
        "ss",
        function()
          if not require("core.registry").is_massive() then require("telescope.builtin").treesitter() end
        end,
        desc = "Search Symbols (Fast)"
      },
      {
        "<leader>ss",
        function()
          if not require("core.registry").is_massive() then require("telescope.builtin").treesitter() end
        end,
        desc = "Search Symbols (Leader)"
      },

      -- 4. DIAGNOSTICS
      { "sd",              function() require("telescope.builtin").diagnostics() end, desc = "Diagnostics (Fast)" },
      { "<leader>sd",      function() require("telescope.builtin").diagnostics() end, desc = "Diagnostics (Leader)" },

      -- 5. CURRENT WORD
      { "sw",              function() require("telescope.builtin").grep_string() end, desc = "Search Word (Fast)" },
      { "<leader>sw",      function() require("telescope.builtin").grep_string() end, desc = "Search Word (Leader)" },

      -- 6. JUMPLIST
      {
        "sj",
        function()
          local has_vis, vis = pcall(require, "features.jumplist")
          if has_vis and vim.fn.stdpath("config"):find("58_nvim_obsn") then
            vis.visualize()
          else
            require("telescope.builtin").jumplist()
          end
        end,
        desc = "Search Jumps"
      },
      {
        "<leader>sj",
        function()
          local has_vis, vis = pcall(require, "features.jumplist")
          if has_vis and vim.fn.stdpath("config"):find("58_nvim_obsn") then
            vis.visualize()
          else
            require("telescope.builtin").jumplist()
          end
        end,
        desc = "Search Jumps (Leader)"
      },

      { "sp", function()
        require("telescope.builtin").find_files({
          prompt_title = "Select Particular Workspace",
          cwd = vim.fn.input("Custom Root: ", vim.fn.getcwd(), "dir")
        })
      end, desc = "Search Particular Path" },
      { "<leader>sp", function()
        require("telescope.builtin").find_files({
          prompt_title = "Select Particular Workspace",
          cwd = vim.fn.input("Custom Root: ", vim.fn.getcwd(), "dir")
        })
      end, desc = "Search Particular Path" },

      -- Standard Leader-only Builtins
      { "<space><space>", function() require("telescope.builtin").buffers() end,     desc = "Buffers" },
      { "<leader><space>", function() require("telescope.builtin").buffers() end,     desc = "Buffers" },
      { "<leader>sh",      function() require("telescope.builtin").help_tags() end,   desc = "Search Help" },
      { "<leader>tt",      function() require("telescope.builtin").builtin() end,     desc = "Telescope Builtins" },
    },
    opts = require('configs.telescope'),
  },

  -- 2. Trouble
  {
    "folke/trouble.nvim",
    cmd = "Trouble",
    opts = {},
    keys = {
      { "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", desc = "Diagnostics (Trouble)" },
      { "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Buffer Diagnostics (Trouble)" },
      { "<leader>cs", "<cmd>Trouble symbols toggle focus=false<cr>", desc = "Symbols (Trouble)" },
      { "<leader>cl", "<cmd>Trouble lsp toggle focus=false win.position=right<cr>", desc = "LSP Outline (Trouble)" },
      { "<leader>xL", "<cmd>Trouble loclist toggle<cr>", desc = "Location List (Trouble)" },
      { "<leader>xQ", "<cmd>Trouble qflist toggle<cr>", desc = "Quickfix List (Trouble)" },
    },
  },

  -- 3. Undotree
  {
    "jiaoshijie/undotree",
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = true,
    cmd = { "UndotreeToggle" },
    keys = {
      { "<leader>u", "<cmd>UndotreeToggle<cr>", desc = "Toggle Undotree" },
      { "<space>u", "<cmd>UndotreeToggle<cr>", desc = "Toggle Undotree (Space)" },
      { "<BS>u", "<cmd>UndotreeToggle<cr>", desc = "Toggle Undotree (Backspace)" },
    },
    config = function(_, opts)
      require("undotree").setup(opts)
      vim.api.nvim_create_user_command("UndotreeToggle", function()
        require("undotree").toggle()
      end, {})
    end,
  },

  -- 4. Oil
  {
    "stevearc/oil.nvim",
    lazy = true,
    opts = {},
    dependencies = { "nvim-tree/nvim-web-devicons" },
    keys = {
      { "<C-->", "<cmd>Oil<cr>", desc = "Open parent directory" },
    },
    cmd = { "Oil" },
  },

  -- 5. Local Jumplist plugin
  {
    dir = vim.fn.stdpath("config"),
    name = "jumplist",
    cmd = { "JumplistToggle" },
    keys = {
      { "<leader>j", "<cmd>JumplistToggle<CR>", desc = "Toggle Jumplist Tree Side Pane" },
      { "<space>j", "<cmd>JumplistToggle<CR>", desc = "Toggle Jumplist Tree Side Pane (Space)" },
      { "<BS>j", "<cmd>JumplistToggle<CR>", desc = "Toggle Jumplist Tree Side Pane (Backspace)" },
    },
    config = function()
      vim.api.nvim_create_user_command("JumplistToggle", function()
        require("features.jumplist").toggle_tree()
      end, {})
    end,
  }
}
