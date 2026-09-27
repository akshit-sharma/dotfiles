-- lua/ui/tabline.lua
local M = {}

-- Compute unique minimal prefixes for parent directory names ONLY for duplicate filenames
local function get_abbreviated_buffer_labels(all_buffers)
  local labels = {}
  local filenames = {}
  local parent_dirs = {}

  -- 1. Collect filenames and parent directories
  for _, bufnr in ipairs(all_buffers) do
    local path = vim.api.nvim_buf_get_name(bufnr)
    if path == "" then
      labels[bufnr] = " [No Name]"
    else
      local filename = vim.fn.fnamemodify(path, ":t")
      local parent = vim.fn.fnamemodify(path, ":h:t")
      
      filenames[bufnr] = filename
      parent_dirs[bufnr] = (parent ~= "" and parent ~= "." and parent ~= "/") and parent or nil
    end
  end

  -- 2. Count filename occurrences to identify duplicates
  local name_counts = {}
  for _, bufnr in ipairs(all_buffers) do
    local name = filenames[bufnr]
    if name then
      name_counts[name] = (name_counts[name] or 0) + 1
    end
  end

  -- 3. Collect parent directories for duplicate files
  local duplicate_parents = {}
  local seen = {}
  for _, bufnr in ipairs(all_buffers) do
    local name = filenames[bufnr]
    local parent = parent_dirs[bufnr]
    if name and name_counts[name] > 1 and parent and not seen[parent] then
      seen[parent] = true
      table.insert(duplicate_parents, parent)
    end
  end

  -- Helper: Get the shortest prefix of a string that is unique within a list
  local function get_unique_prefix(str, list)
    for len = 1, #str do
      local prefix = string.sub(str, 1, len)
      local is_unique = true
      for _, other in ipairs(list) do
        if other ~= str and string.sub(other, 1, len) == prefix then
          is_unique = false
          break
        end
      end
      if is_unique then return prefix end
    end
    return str
  end

  -- 4. Build the final tab labels
  for _, bufnr in ipairs(all_buffers) do
    if not labels[bufnr] then
      local name = filenames[bufnr]
      local parent = parent_dirs[bufnr]
      if name then
        if name_counts[name] > 1 and parent then
          local prefix = get_unique_prefix(parent, duplicate_parents)
          labels[bufnr] = prefix .. "/" .. name
        else
          labels[bufnr] = name
        end
      else
        labels[bufnr] = " [No Name]"
      end
    end
  end

  return labels
end

-- Helper: Get Icon for buffer filename
local function get_buffer_icon(bufnr)
  local path = vim.api.nvim_buf_get_name(bufnr)
  if path == "" then return "" end
  local filename = vim.fn.fnamemodify(path, ":t")
  local has_devicons, devicons = pcall(require, "nvim-web-devicons")
  if has_devicons then
    local ext = vim.fn.fnamemodify(path, ":e")
    return devicons.get_icon(filename, ext, { default = true }) .. " "
  end
  return ""
end

function M.get()
  local parts = {}
  local current_buf = vim.api.nvim_get_current_buf()
  
  if not vim.t.tab_buffers then vim.t.tab_buffers = {} end

  -- 1. Filter and Clean
  local active_list = {}
  for _, b in ipairs(vim.t.tab_buffers) do
    if vim.api.nvim_buf_is_valid(b) and vim.bo[b].buflisted then
      table.insert(active_list, b)
    end
  end
  vim.t.tab_buffers = active_list

  -- 2. Pre-compute abbreviated unique labels for all buffers
  local labels = get_abbreviated_buffer_labels(active_list)

  -- 3. LEFT SIDE: Sequenced Buffers with Unique Names
  for i, bufnr in ipairs(active_list) do
    local name = labels[bufnr] or " [No Name]"
    local icon = get_buffer_icon(bufnr)
    local mod = vim.bo[bufnr].modified and " ●" or ""
    
    -- Highlight active
    local hl = (bufnr == current_buf) and "%#TabLineSel#" or "%#TabLine#"
    
    -- Structure: [Index] [Icon] [Name] [Mod]
    table.insert(parts, string.format("%s %d: %s%s%s ", hl, i, icon, name, mod))
  end

  table.insert(parts, "%#TabLineFill#%=")

  -- 4. RIGHT SIDE: Tabpages
  local tabs = vim.api.nvim_list_tabpages()
  if #tabs > 1 then
    local current_tab = vim.api.nvim_get_current_tabpage()
    for i, tabpage in ipairs(tabs) do
      local hl = (tabpage == current_tab) and "%#TabLineSel#" or "%#TabLine#"
      table.insert(parts, string.format("%s Tab %d ", hl, i))
    end
  end

  return table.concat(parts)
end

function M.setup()
  vim.o.showtabline = 2
  vim.o.tabline = "%!v:lua.require('ui.tabline').get()"

  vim.api.nvim_create_autocmd("BufEnter", {
    callback = function()
      local bufnr = vim.api.nvim_get_current_buf()
      if vim.bo[bufnr].buflisted and vim.bo[bufnr].buftype == "" then
        local tab_bufs = vim.t.tab_buffers or {}
        if not vim.tbl_contains(tab_bufs, bufnr) then
          table.insert(tab_bufs, bufnr)
          vim.t.tab_buffers = tab_bufs
        end
      end
    end
  })
end

return M
