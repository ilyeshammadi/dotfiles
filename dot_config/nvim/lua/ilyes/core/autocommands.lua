vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('ilyes-highlight-yank', { clear = true }),
  callback = function()
    vim.hl.on_yank()
  end,
})

-- `vim.lsp.status()` drains a ring buffer, so it shows each message once then
-- goes blank. Track progress per token ourselves so it persists until done.
local lsp_progress = {}

_G.lsp_status = function()
  local parts = {}
  for _, p in pairs(lsp_progress) do
    local percentage = p.percentage and (p.percentage .. '%: ') or ''
    parts[#parts + 1] = percentage .. (p.title or '') .. (p.message and (' ' .. p.message) or '')
  end
  return table.concat(parts, ', ')
end

vim.api.nvim_create_autocmd('LspProgress', {
  desc = 'Track LSP progress for the statusline (see `_G.lsp_status`)',
  group = vim.api.nvim_create_augroup('ilyes-lsp-progress', { clear = true }),
  callback = function(ev)
    local value = ev.data.params.value
    local key = ev.data.client_id .. ':' .. tostring(ev.data.params.token)

    if value.kind == 'end' then
      lsp_progress[key] = nil
    else
      -- `report`/`end` messages don't repeat `title`, so merge over the prior entry.
      lsp_progress[key] = vim.tbl_extend('force', lsp_progress[key] or {}, value)
    end

    vim.cmd.redrawstatus()
  end,
})

vim.api.nvim_create_autocmd('BufReadPost', {
  desc = 'Restore cursor position in file (see `:help restore-cursor`)',
  group = vim.api.nvim_create_augroup('ilyes-restore-cursor', { clear = true }),
  callback = function(ev)
    local ft = vim.bo[ev.buf].filetype
    local line = vim.api.nvim_buf_get_mark(ev.buf, '"')[1]
    if not ft:match 'commit' and not ft:match 'rebase' and line > 1 and line <= vim.api.nvim_buf_line_count(ev.buf) then
      vim.cmd 'normal! g`"'
    end
  end,
})

-- Show the colorcolumn (right after textwidth) while any line in the buffer is longer than it.
vim.api.nvim_create_autocmd({ 'TextChanged', 'TextChangedI', 'BufEnter', 'WinEnter' }, {
  group = vim.api.nvim_create_augroup('ilyes-overlength', { clear = true }),
  callback = function()
    local tw = vim.bo.textwidth
    vim.wo.colorcolumn = tw > 0 and vim.fn.search('\\%>' .. tw .. 'v.', 'nw') > 0 and '+1' or ''
  end,
})

-- Sends prompt to the agent running next to nvim in tmux.
local actions = { 'ask', 'fix', 'refactor', 'review', 'test' }
local agents = { pi = true, claude = true, codex = true, opencode = true }
vim.api.nvim_create_user_command('Agent', function(o)
  -- find the pane whose tty runs an agent (argv[0] or argv[1], e.g. `node /path/pi`)
  local pane
  for _, l in ipairs(vim.fn.systemlist { 'tmux', 'list-panes', '-F', '#{pane_id} #{pane_tty}' }) do
    local id, tty = l:match '^(%S+) (%S+)$'
    for _, args in ipairs(vim.fn.systemlist { 'ps', '-o', 'args=', '-t', tty }) do
      local a0, a1 = args:match '^(%S+)%s*(%S*)'
      if agents[vim.fs.basename(a0)] or agents[vim.fs.basename(a1)] then
        pane = id
      end
    end
  end
  if not pane then
    return vim.notify 'No agent pane in this window'
  end

  -- first word is the action; anything else is a question
  local action, text = o.args:match '^(%S+)%s*(.*)$'
  if not vim.tbl_contains(actions, action) then
    action, text = 'ask', o.args
  end

  -- build the message
  local lines = o.line1 == o.line2 and o.line1 or (o.line1 .. '-' .. o.line2)
  local msg = {
    vim.trim('[' .. action .. '] ' .. text),
    '',
    '`' .. vim.fn.expand '%:.' .. ':' .. lines .. '`',
    '',
    '```' .. vim.bo.filetype,
    table.concat(vim.api.nvim_buf_get_lines(0, o.line1 - 1, o.line2, false), '\n'),
    '```',
  }

  -- errors and warnings on the selected lines
  local level = vim.diagnostic.severity --[[@as table<integer|string, string|integer>]]
  ---@diagnostic disable-next-line: param-type-mismatch
  for _, d in ipairs(vim.diagnostic.get(0, { severity = { min = level.WARN } })) do
    local line = d.lnum + 1
    if line >= o.line1 and line <= o.line2 then
      table.insert(msg, ('\n- %s line %d: %s'):format(level[d.severity], line, d.message))
    end
  end

  -- paste it and press Enter
  vim.fn.system({ 'tmux', 'load-buffer', '-b', 'agent', '-' }, table.concat(msg, '\n'))
  vim.fn.system { 'tmux', 'paste-buffer', '-p', '-d', '-b', 'agent', '-t', pane }
  vim.fn.system { 'tmux', 'send-keys', '-t', pane, 'Enter' }
end, {
  range = true,
  nargs = '+',
  -- setup the autocomplete for the actions
  complete = function(lead)
    return vim
      ---@diagnostic disable-next-line: redundant-parameter
      .iter(actions)
      :filter(function(a)
        return vim.startswith(a, lead)
      end)
      :totable()
  end,
  desc = 'Send the selected text with context to one of the pre-defined agents',
})
