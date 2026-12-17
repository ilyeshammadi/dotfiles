-- `vim.pack` only installs and `:packadd`s; each `setup()` lives in
-- `ilyes.plugins.*`, required below. No dependency resolution, so that
-- order is the dependency graph.

-- Built into Neovim's runtime (no plugin needed), just not loaded by default.
-- Adds `:Cfilter[!] /pattern/`: keeps only quickfix entries matching `pattern`
-- (filename or text), or with `!` drops matches instead of keeping them.
-- Operates on the *current* quickfix list and pushes a new one, so `[Q`/`:colder`
-- still gets back the unfiltered list.
--
--   :Cfilter /_test/         keep entries mentioning `_test` (e.g. file_test.go)
--   :Cfilter! /_test/        drop entries mentioning `_test`
--   :Cfilter /TestAdd/       keep only a specific failing test
--   :Cfilter /\.go$/         regex: keep entries whose text ends in `.go`
--   :Cfilter /vendor\//      regex: drop entries from a vendor/ path (combine with !)
vim.cmd.packadd 'cfilter'

-- Must be registered before the first `vim.pack.add()` or it misses a fresh install.
vim.api.nvim_create_autocmd('PackChanged', {
  group = vim.api.nvim_create_augroup('ilyes-pack-build', { clear = true }),
  callback = function(ev)
    if ev.data.spec.name == 'nvim-treesitter' and ev.data.kind == 'update' then
      if not ev.data.active then
        vim.cmd.packadd 'nvim-treesitter'
      end
      vim.cmd 'TSUpdate'
    end
  end,
})

vim.pack.add {
  'https://github.com/nvim-lua/plenary.nvim',

  { src = 'https://github.com/rose-pine/neovim', name = 'rose-pine' },

  { src = 'https://github.com/echasnovski/mini.nvim', version = vim.version.range '*' },
  'https://github.com/folke/snacks.nvim',

  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter-context', version = 'master' },

  -- Must precede nvim-lspconfig: supplies the LSP capabilities.
  'https://github.com/rafamadriz/friendly-snippets',
  { src = 'https://github.com/saghen/blink.cmp', version = vim.version.range '1.*' },

  'https://github.com/neovim/nvim-lspconfig',

  'https://github.com/stevearc/conform.nvim',
  'https://github.com/folke/which-key.nvim',
  'https://github.com/stevearc/oil.nvim',
  'https://github.com/hedyhli/outline.nvim',
  'https://github.com/crispgm/nvim-tabline',
  { src = 'https://github.com/ThePrimeagen/harpoon', version = 'harpoon2' },
  'https://github.com/christoomey/vim-tmux-navigator',

  'https://github.com/obsidian-nvim/obsidian.nvim',
  { src = 'https://github.com/igorlfs/nvim-dap-view', version = vim.version.range '1.*' },
}

-- Colorscheme first, so a slow plugin below can't leave the UI unstyled.
require 'ilyes.plugins.colorscheme'
-- Before snacks: mini.icons mocks nvim-web-devicons for everything after.
require 'ilyes.plugins.mini'
require 'ilyes.plugins.snacks'
require 'ilyes.plugins.treesitter'
require 'ilyes.plugins.blink'
require 'ilyes.plugins.lsp'
require 'ilyes.plugins.conform'
require 'ilyes.plugins.oil'
require 'ilyes.plugins.outline'
require('tabline').setup {}
require 'ilyes.plugins.obsidian'
require 'ilyes.plugins.which-key'

-- Not needed for the first screen.
vim.schedule(function()
  vim.pack.add {
    -- Debug setup
    'https://github.com/nvim-neotest/nvim-nio',
    'https://github.com/antoinemadec/FixCursorHold.nvim',
    'https://github.com/nvim-neotest/neotest',
    'https://github.com/nvim-neotest/neotest-python',
    'https://github.com/fredrikaverpil/neotest-golang',
    'https://github.com/mfussenegger/nvim-dap',
    'https://github.com/mfussenegger/nvim-dap-python',
    'https://github.com/leoluz/nvim-dap-go',
  }

  require 'ilyes.plugins.neotest'
  require 'ilyes.plugins.dap'
end)
