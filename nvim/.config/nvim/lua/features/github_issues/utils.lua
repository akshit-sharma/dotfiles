local M = {}

--- Resolves the best directory context to run `gh` commands.
--- It checks the current buffer first, then looks at other open buffers to find
--- a real file path, falling back to Neovim's working directory.
function M.get_gh_cwd()
  -- 1. Check current buffer
  local buf_name = vim.api.nvim_buf_get_name(0)
  if buf_name and buf_name ~= "" and not buf_name:match("^%w+://") then
    local dir = vim.fn.fnamemodify(buf_name, ":p:h")
    if vim.fn.isdirectory(dir) == 1 then
      return dir
    end
  end

  -- 2. Fallback: Search all open buffers to find a real file path
  local bufs = vim.api.nvim_list_bufs()
  for _, bufnr in ipairs(bufs) do
    if vim.api.nvim_buf_is_valid(bufnr) and vim.api.nvim_buf_is_loaded(bufnr) then
      local name = vim.api.nvim_buf_get_name(bufnr)
      if name and name ~= "" and not name:match("^%w+://") then
        local dir = vim.fn.fnamemodify(name, ":p:h")
        if vim.fn.isdirectory(dir) == 1 then
          return dir
        end
      end
    end
  end

  -- 3. Final fallback: Neovim's current working directory
  return vim.fn.getcwd()
end

return M
