return {
  {
    "hat0uma/csvview.nvim",
    ft = { "csv", "tsv" },
    cmd = { "CsvViewEnable", "CsvViewDisable", "CsvViewToggle" },
    keys = {
      { "<leader>cv", "<cmd>CsvViewToggle<CR>", ft = { "csv", "tsv" }, desc = "Toggle CSV View" },
    },
    ---@module "csvview"
    ---@type CsvView.Options
    opts = {
      parser = { comments = { "#", "//" } },
      view = {
        display_mode = "border",
      },
      keymaps = {
        -- Text objects for selecting a cell/field
        textobject_field_inner = { "if", mode = { "o", "x" } },
        textobject_field_outer = { "af", mode = { "o", "x" } },
        -- Vim-like motions for cells (fields) and rows
        jump_next_field_end = { "]f", mode = { "n", "v" } },
        jump_prev_field_end = { "[f", mode = { "n", "v" } },
        jump_next_row = { "]r", mode = { "n", "v" } },
        jump_prev_row = { "[r", mode = { "n", "v" } },
      },
    },
    config = function(_, opts)
      require("csvview").setup(opts)

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("csvview-auto-enable", { clear = true }),
        pattern = { "csv", "tsv" },
        callback = function(args)
          if not vim.b[args.buf].perf_mode then
            vim.cmd("CsvViewEnable")
          end
        end,
      })
    end,
  },
}
