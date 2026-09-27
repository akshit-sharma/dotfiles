local utils = require("features.github_issues.utils")
local M = {}

function M.open()
  local buf = vim.api.nvim_create_buf(false, true)
  
  local width = math.floor(vim.o.columns * 0.85)
  local height = math.floor(vim.o.lines * 0.80)
  local row = math.floor((vim.o.lines - height) / 2)
  local col = math.floor((vim.o.columns - width) / 2)
  
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = "rounded",
    title = " GitHub Interactive Browser (gh-issue) ",
    title_pos = "center",
  })
  
  local temp_file = vim.fn.tempname()
  local gh_cwd = utils.get_gh_cwd()

  -- Run interactive fzf over gh issue list with preview, and redirect selection to tempfile
  local cmd = {
    "bash", "-i", "-c",
    string.format(
      "gh issue list --limit 300 | fzf --header 'Select Issue (CR to open in split, Ctrl+C to cancel)' --preview 'gh issue view {1}' --preview-window='right:60%%:wrap' > %s",
      vim.fn.shellescape(temp_file)
    )
  }

  vim.fn.termopen(cmd, {
    cwd = gh_cwd,
    on_exit = function()
      -- Close the floating window
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end

      -- Read selected issue from temp file
      if vim.fn.filereadable(temp_file) == 1 then
        local lines = vim.fn.readfile(temp_file)
        vim.fn.delete(temp_file)

        if #lines > 0 and lines[1] ~= "" then
          -- Parse issue number (first word in the line)
          local issue_num = lines[1]:match("^(%d+)")
          if issue_num then
            vim.schedule(function()
              require("features.github_issues.viewer").open_issue(tonumber(issue_num))
            end)
          end
        end
      end
    end
  })
  
  vim.cmd("startinsert")
end

return M
