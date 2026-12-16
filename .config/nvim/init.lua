-- Author: Evan Wise
-- Revision Date: 2024-09-20
-- Purpose: Configuration file for neovim text editor

local util = require('util')

-- Globals

vim.g.netrw_liststyle = 3    -- Use tree style for netrw
vim.g.netrw_banner = 0       -- Do not show banner for netrw
vim.g.netrw_browse_split = 4 -- Open netrw in a vertical split
vim.g.netrw_winsize = 25     -- Set netrw split width to 25
vim.g.netrw_altv = 1         -- Open netrw in a vertical split

-- Keep the Markdown filetype plugin from indenting with 4 spaces, which fights
-- the formatter.
vim.g.markdown_recommended_style = 0

-- Options

-- Indent
vim.opt.tabstop = 2        -- TAB is visually represented by 2 spaces
vim.opt.expandtab = true   -- Pressing TAB inserts spaces
vim.opt.softtabstop = 2    -- Number of spaces to insert when pressing TAB
vim.opt.shiftwidth = 2     -- Number of spaces inserted when indenting
vim.opt.smartindent = true -- Automatically indent on new lines

-- Misc
vim.opt.number = true         -- Show line numbers
vim.opt.relativenumber = true -- Show relative line numbers, together gives hybrid line numbers
vim.opt.textwidth = 80        -- Wrap text at 80 characters
vim.opt.colorcolumn = '80'    -- Highlight column 80

-- Keymaps

-- Make j and k sane with line wrapping
vim.keymap.set('n', 'j', 'gj', { silent = true })
vim.keymap.set('n', 'k', 'gk', { silent = true })

-- Use Q for formatting, I do not use Ex mode
-- NOTE: using gw instead of gq since gq uses LSP formatting by default, see
-- this PR: https://github.com/neovim/neovim/pull/19677
vim.keymap.set('n', 'Q', 'gw', { silent = true })
vim.keymap.set('n', 'QQ', 'gww', { silent = true })

-- Use [b and ]b to navigate buffers
vim.keymap.set('n', '[b', ':bp<CR>', { silent = true })
vim.keymap.set('n', ']b', ':bn<CR>', { silent = true })

-- Copy file to clipboard and variations.
vim.keymap.set('n', '<leader>cr', ':let @+ = expand(\'%\')<CR>')
vim.keymap.set('n', '<leader>cf', ':let @+ = expand(\'%:t\')<CR>')
vim.keymap.set('n', '<leader>ca', ':let @+ = expand(\'%:p\')<CR>')

-- Commands

-- Format file with biome, following the prettier config if the project uses
-- prettier
vim.api.nvim_create_user_command('Format',
  function()
    local pos = vim.api.nvim_win_get_cursor(0)
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    local file = vim.api.nvim_buf_get_name(0)

    local cmd = util.find_bin('biome', file) .. ' format --stdin-file-path=' .. vim.fn.shellescape(file)
    -- A project's biome config is used as is. Without one, follow its prettier
    -- config if it has one, otherwise ask for spaces since biome defaults to
    -- tabs.
    if not util.has_biome_config(file) then
      local flags = util.prettier_flags(file)
      if flags then
        cmd = cmd .. ' ' .. table.concat(flags, ' ')
      else
        cmd = cmd .. ' --indent-style=space'
        -- Wrap Markdown prose; tables are left unwrapped.
        if file:match('%.md$') then
          cmd = cmd .. ' --md-formatter-prose-wrap=always'
        end
      end
    end
    -- HTML formatting is experimental and off by default.
    if file:match('%.html$') then
      cmd = cmd .. ' --html-formatter-enabled=true'
    end
    -- Biome looks for its config starting from the working directory.
    local dir = vim.fs.dirname(file)
    if vim.fn.isdirectory(dir) == 1 then
      cmd = 'cd ' .. vim.fn.shellescape(dir) .. ' && ' .. cmd
    end

    local exit_code, result, error = util.run_command(cmd, table.concat(lines, '\n') .. '\n')
    if exit_code ~= 0 then
      print("Command '" .. cmd .. "' failed with exit code: " .. exit_code)
      print("Error: " .. error)
      return
    end

    if result ~= '' then
      local new_lines = vim.split((result:gsub('\n$', '')), '\n')
      vim.api.nvim_buf_set_lines(0, 0, -1, false, new_lines)
    end

    local row, col = pos[1], pos[2]
    row = math.min(row, vim.api.nvim_buf_line_count(0))
    vim.api.nvim_win_set_cursor(0, { row, col })
  end,
  { nargs = 0, range = true }
);

-- Open project drawer
vim.api.nvim_create_user_command('Drawer', 'Vexplore  .', { nargs = 0 });

-- Autocommands

-- Format *.js, *.ts, *.jsx, *.tsx, *.json, *.html, *.css, *.md files with
-- :Format on save.
vim.api.nvim_create_augroup('FormatOnSave', {});
vim.api.nvim_create_autocmd({
  'BufWritePre',
}, {
  pattern = { '*.js', '*.ts', '*.jsx', '*.tsx', '*.json', '*.html', '*.css', '*.md' },
  group = 'FormatOnSave',
  callback = function()
    vim.cmd('Format')
  end,
});

-- Install lazy.nvim if not already done.
util.bootstrap_lazy()

-- Configure Plugins

require('lazy').setup({
  -- Automagic plugin import from lua/plugins spec files
  spec = {
    { import = 'plugins' },
  },
  -- Check for updates
  checker = { enabled = true },
  -- The config is mounted read-only in dev containers, so keep the lockfile
  -- out of it there.
  lockfile = vim.env.DEVCONTAINER and (vim.fn.stdpath('state') .. '/lazy-lock.json')
    or (vim.fn.stdpath('config') .. '/lazy-lock.json'),
})

