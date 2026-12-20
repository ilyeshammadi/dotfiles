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
visits.setup()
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

map('n', ',', function()
  visits.select_path(nil, visitsOpts)
end, { silent = true })
map('n', '<C-s>', function()
  visits.add_label(visitsOpts.filter)
	visits.write_index()
end, { silent = true })
map('n', '<Left>', function()
  visits.iterate_paths('forward', nil, visitsOpts)
  vim.cmd 'norm zz'
end, { silent = true })
map('n', '<Right>', function()
  visits.iterate_paths('backward', nil, visitsOpts)
  vim.cmd 'norm zz'
end, { silent = true })
