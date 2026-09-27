local utils = require("features.github_issues.utils")
local M = {}

-- Renders GitHub Issue JSON structured into Markdown lines
local function format_issue_to_markdown(issue)
  local lines = {}
  table.insert(lines, "# " .. issue.title .. " (#" .. issue.number .. ")")
  table.insert(lines, "* **State**: " .. (issue.state or "UNKNOWN"))
  table.insert(lines, "* **Author**: @" .. (issue.author.login or "ghost"))
  
  if issue.labels and #issue.labels > 0 then
    local labels = {}
    for _, l in ipairs(issue.labels) do table.insert(labels, l.name) end
    table.insert(lines, "* **Labels**: " .. table.concat(labels, ", "))
  end
  table.insert(lines, "")
  table.insert(lines, "---")
  table.insert(lines, "")
  
  -- Add body
  if issue.body and issue.body ~= "" then
    for _, line in ipairs(vim.split(issue.body, "\n")) do
      table.insert(lines, line)
    end
  else
    table.insert(lines, "*No description provided.*")
  end
  
  table.insert(lines, "")
  table.insert(lines, "---")
  table.insert(lines, "## Comments (" .. #issue.comments .. ")")
  table.insert(lines, "")

  for _, comment in ipairs(issue.comments) do
    table.insert(lines, "### @" .. comment.author.login .. " (" .. comment.createdAt .. ")")
    for _, line in ipairs(vim.split(comment.body, "\n")) do
      table.insert(lines, line)
    end
    table.insert(lines, "")
  end

  return lines
end

function M.open_issue(issue_num)
  local cwd = utils.get_gh_cwd()
  local cmd = { "gh", "issue", "view", tostring(issue_num), "--json", "number,title,body,state,author,labels,comments" }
  
  -- Run asynchronously to prevent UI block
  vim.system(cmd, { text = true, cwd = cwd }, function(obj)
    if obj.code ~= 0 then
      vim.schedule(function()
        vim.notify("Error loading issue details: " .. (obj.stderr or ""), vim.log.levels.ERROR)
      end)
      return
    end

    local ok, issue = pcall(vim.json.decode, obj.stdout)
    if not ok or not issue then
      vim.schedule(function()
        vim.notify("Error parsing issue data", vim.log.levels.ERROR)
      end)
      return
    end

    vim.schedule(function()
      local formatted_lines = format_issue_to_markdown(issue)
      
      -- Open vertical split
      vim.cmd("vsplit")
      local win = vim.api.nvim_get_current_win()
      local buf = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_win_set_buf(win, buf)
      
      -- Set buffer contents
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, formatted_lines)
      
      -- Set buffer properties to prevent accidental saves and leverage Markdown highlight
      vim.api.nvim_buf_set_name(buf, "GitHub Issue #" .. issue_num)
      vim.bo[buf].filetype = "markdown"
      vim.bo[buf].buftype = "nofile"
      vim.bo[buf].bufhidden = "wipe"
      vim.bo[buf].swapfile = false
      vim.bo[buf].modifiable = false
      vim.bo[buf].readonly = true
      
      -- Respect performance guard configurations
      vim.wo[win].wrap = true
      vim.wo[win].relativenumber = false
      vim.wo[win].number = true
      
      -- Map buffer-local interactive actions
      local function map(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { buffer = buf, silent = true, desc = desc })
      end

      -- Close issue window
      map("n", "q", "<cmd>close<CR>", "Close Issue Viewer")
      
      -- Open browser fallback
      map("n", "<leader>go", function()
        vim.fn.system({ "gh", "issue", "view", tostring(issue_num), "--web" })
      end, "Open in Browser")

      -- Write comment action
      map("n", "c", function()
        vim.ui.input({ prompt = "Add Comment: " }, function(input)
          if not input or input == "" then return end
          vim.notify("Posting comment...", vim.log.levels.INFO)
          
          vim.system({ "gh", "issue", "comment", tostring(issue_num), "-b", input }, { cwd = cwd }, function(c_obj)
            if c_obj.code == 0 then
              vim.schedule(function()
                vim.notify("Comment posted!", vim.log.levels.INFO)
                vim.cmd("close") -- close current split
                M.open_issue(issue_num) -- reopen to refresh list
              end)
            else
              vim.schedule(function()
                vim.notify("Failed to post comment.", vim.log.levels.ERROR)
              end)
            end
          end)
        end)
      end, "Reply to Issue")
    end)
  end)
end

return M
