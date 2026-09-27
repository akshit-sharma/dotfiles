local M = {}

function M.setup()
  vim.api.nvim_create_user_command("GhIssues", function()
    require("features.github_issues.picker").open_picker()
  end, {})
  
  vim.api.nvim_create_user_command("GhIssue", function(opts)
    local num = tonumber(opts.args)
    if num then
      require("features.github_issues.viewer").open_issue(num)
    else
      vim.notify("Please specify an issue number (e.g. :GhIssue 123)", vim.log.levels.WARN)
    end
  end, { nargs = 1 })

  vim.api.nvim_create_user_command("GhDash", function()
    require("features.github_issues.dash").open()
  end, {})
end

return M
