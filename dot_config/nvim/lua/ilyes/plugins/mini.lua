-- First: mocks nvim-web-devicons for every plugin loaded after it.
require('mini.icons').setup()
MiniIcons.mock_nvim_web_devicons()

require('mini.bracketed').setup {
  diagnostic = { options = { float = false, severity = vim.diagnostic.severity.ERROR } },
}
require('mini.ai').setup()
require('mini.surround').setup()
require('mini.pairs').setup()
require('mini.diff').setup {
  view = {
    style = 'sign',
    signs = { add = '▎', change = '▎', delete = '󰐊' },
  },
}

local hipatterns = require 'mini.hipatterns'
hipatterns.setup {
  highlighters = {
    -- Highlight hex color strings (`#rrggbb`) using that color
    hex_color = hipatterns.gen_highlighter.hex_color(),
  },
}

vim.keymap.set('n', 'go', MiniDiff.toggle_overlay, { desc = 'Toggle diff overlay' })

-- Mini Visits
local visits = require 'mini.visits'
visits.setup { silent = true }
local visitsOpts = {
  filter = 'bookmark',
  -- stable order, so Left/Right cycling doesn't shuffle with recency
  sort = function(paths)
    table.sort(paths, function(a, b)
      return a.path < b.path
    end)
    return paths
  end,
}
local map = vim.keymap.set

-- Open menu with bookmarked files
map('n', ',', function()
  visits.select_path(nil, visitsOpts)
end, { silent = true })

-- Bookmark current file
map('n', '<C-s>', function()
  local p = vim.api.nvim_buf_get_name(0)
  if vim.tbl_contains(visits.list_paths(nil, visitsOpts), p) then
    visits.remove_label 'bookmark'
  else
    visits.add_label 'bookmark'
  end
  visits.write_index()
end, { silent = true })

-- Go to the next file in the list
map('n', '<Left>', function()
  visits.iterate_paths('forward', nil, visitsOpts)
  vim.cmd 'norm zz'
end, { silent = true })

-- Go to the previous file in the list
map('n', '<Right>', function()
  visits.iterate_paths('backward', nil, visitsOpts)
  vim.cmd 'norm zz'
end, { silent = true })
