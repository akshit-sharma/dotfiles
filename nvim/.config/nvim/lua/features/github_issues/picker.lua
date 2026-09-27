local utils = require("features.github_issues.utils")
local pickers = require("telescope.pickers")
local finders = require("telescope.finders")
local conf = require("telescope.config").values
local actions = require("telescope.actions")
local action_state = require("telescope.actions.state")

local M = {}

function M.open_picker()
  -- Fetch issues asynchronously using system command
  local cmd = { "gh", "issue", "list", "--json", "number,title,state,updatedAt,labels,author", "--limit", "300" }
  
  vim.system(cmd, { text = true, cwd = utils.get_gh_cwd() }, function(obj)
    if obj.code ~= 0 then
      vim.schedule(function()
        vim.notify("Failed to run gh issue list. Ensure you are in a git repo and authenticated.", vim.log.levels.ERROR)
      end)
      return
    end

    local ok, issues = pcall(vim.json.decode, obj.stdout)
    if not ok or not issues then
      vim.schedule(function()
        vim.notify("Failed to parse GitHub issues JSON.", vim.log.levels.ERROR)
      end)
      return
    end

    vim.schedule(function()
      pickers.new({}, {
        prompt_title = "GitHub Issues",
        finder = finders.new_table({
          results = issues,
          entry_maker = function(entry)
            local labels = {}
            for _, l in ipairs(entry.labels or {}) do table.insert(labels, l.name) end
            local label_str = #labels > 0 and (" [" .. table.concat(labels, ", ") .. "]") or ""
            
            return {
              value = entry,
              display = string.format("#%-5d %-55s %s", entry.number, entry.title, label_str),
              ordinal = string.format("%d %s", entry.number, entry.title),
            }
          end,
        }),
        sorter = conf.generic_sorter({}),
        attach_mappings = function(prompt_bufnr, map)
          actions.select_default:replace(function()
            actions.close(prompt_bufnr)
            local selection = action_state.get_selected_entry()
            if selection then
              require("features.github_issues.viewer").open_issue(selection.value.number)
            end
          end)
          return true
        end,
      }):find()
    end)
  end)
end

return M
