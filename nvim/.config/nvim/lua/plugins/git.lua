return {
  -- 1. Gitsigns
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      signs = {
        add          = { text = '┃' },
        change       = { text = '┃' },
        delete       = { text = '_' },
        topdelete    = { text = '‾' },
        changedelete = { text = '~' },
        untracked    = { text = '┆' },
      },
      on_attach = function(bufnr)
        local gitsigns = require('gitsigns')

        local function map(mode, l, r, opts)
          opts = opts or {}
          opts.buffer = bufnr
          vim.keymap.set(mode, l, r, opts)
        end

        -- Navigation: [h and ]h for hunks
        map('n', ']h', function()
          if vim.wo.diff then
            vim.cmd.normal({']c', bang = true})
          else
            gitsigns.nav_hunk('next')
          end
        end, { desc = "Next Git Hunk" })

        map('n', '[h', function()
          if vim.wo.diff then
            vim.cmd.normal({'[c', bang = true})
          else
            gitsigns.nav_hunk('prev')
          end
        end, { desc = "Prev Git Hunk" })

        -- Actions
        map('n', '<leader>hs', gitsigns.stage_hunk, { desc = "Stage Hunk" })
        map('n', '<leader>hr', gitsigns.reset_hunk, { desc = "Reset Hunk" })
        map('v', '<leader>hs', function() gitsigns.stage_hunk {vim.fn.line('.'), vim.fn.line('v')} end, { desc = "Stage Selected" })
        map('v', '<leader>hr', function() gitsigns.reset_hunk {vim.fn.line('.'), vim.fn.line('v')} end, { desc = "Reset Selected" })
        map('n', '<leader>hS', gitsigns.stage_buffer, { desc = "Stage Buffer" })
        map('n', '<leader>hu', gitsigns.undo_stage_hunk, { desc = "Undo Stage Hunk" })
        map('n', '<leader>hR', gitsigns.reset_buffer, { desc = "Reset Buffer" })
        map('n', '<leader>hp', gitsigns.preview_hunk, { desc = "Preview Hunk" })
        map('n', '<leader>hb', function() gitsigns.blame_line{full=true} end, { desc = "Blame Line" })
        map('n', '<leader>tb', gitsigns.toggle_current_line_blame, { desc = "Toggle Blame Line" })
        map('n', '<leader>hd', gitsigns.diffthis, { desc = "Diff Hunk" })
        map('n', '<leader>hD', function() gitsigns.diffthis('~') end, { desc = "Diff Hunk (Last Commit)" })
        map('n', '<leader>td', gitsigns.toggle_deleted, { desc = "Toggle Deleted" })

        -- Text object
        map({'o', 'x'}, 'ih', ':<C-U>Gitsigns select_hunk<CR>', { desc = "Select Hunk" })
      end
    }
  },

  -- 2. Git Conflict
  {
    "akinsho/git-conflict.nvim",
    version = "*",
    config = function()
      require("git-conflict").setup({
        default_mappings = true, -- Adds: co (ours), ct (theirs), cb (both), cn (none), [x, ]x
        disable_diagnostics = false,
        highlights = {
          incoming = 'DiffAdd',
          current = 'DiffText',
        }
      })

      local function update_conflict_count(buf)
        if not buf or not vim.api.nvim_buf_is_valid(buf) then return end
        
        -- Avoid scanning massive files (> 15000 lines)
        local line_count = vim.api.nvim_buf_line_count(buf)
        if line_count > 15000 then
          vim.b[buf].conflict_count = 0
          return
        end

        local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
        local count = 0
        for _, line in ipairs(lines) do
          if line:match("^<<<<<<< ") then
            count = count + 1
          end
        end
        vim.b[buf].conflict_count = count
        
        vim.schedule(function()
          vim.cmd("redrawstatus")
        end)
      end

      -- Automatically pop up a warning notification and calculate conflict count
      vim.api.nvim_create_autocmd({ "BufReadPost", "TextChanged", "TextChangedI", "BufWritePost" }, {
        callback = function(args)
          update_conflict_count(args.buf)
          
          -- On initial read, also pop up a notification if conflicts exist
          if args.event == "BufReadPost" then
            local count = vim.b[args.buf].conflict_count or 0
            if count > 0 then
              vim.schedule(function()
                vim.notify("⚠️ WARNING: This file has " .. count .. " unresolved merge conflicts!", vim.log.levels.WARN)
              end)
            end
          end
        end,
      })
    end
  },

  -- 3. Diffview
  {
    "sindrets/diffview.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewToggleFiles", "DiffviewFocusFiles" },
    keys = {
      { "<leader>gD", "<cmd>DiffviewOpen<cr>", desc = "Git Diffview Open" },
      { "<leader>gc", "<cmd>DiffviewClose<cr>", desc = "Git Diffview Close" },
      { "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "Git File History" },
    },
    opts = {
      enhanced_diff_hl = true,
      hooks = {
        diff_buf_read = function(bufnr)
          vim.opt_local.wrap = false
        end,
      },
    },
  }
}
