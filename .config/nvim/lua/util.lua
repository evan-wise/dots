-- Author: Evan Wise
-- Revision Date: 2024-08-10
-- Purpose: Utility functions for neovim init.lua configuration file

local util = {}

function util.run_command(cmd, input)
  local tmp_input = os.tmpname()
  local tmp_output = os.tmpname()
  local tmp_error = os.tmpname()

  local input_file = io.open(tmp_input, 'w')
  if input_file == nil then
    print("Failed to open input file: " .. tmp_input)
    return
  end

  input_file:write(input)
  input_file:close()

  local exit_code = os.execute(cmd .. ' < ' .. tmp_input .. ' > ' .. tmp_output .. ' 2> ' .. tmp_error)

  local output_file = io.open(tmp_output, 'r')
  if output_file == nil then
    print("Failed to open output file: " .. tmp_output)
    return
  end
  local output = output_file:read('*a')
  output_file:close()

  local error_file = io.open(tmp_error, 'r')
  if error_file == nil then
    print("Failed to open error file: " .. tmp_error)
    return
  end
  local error = error_file:read('*a')
  error_file:close()

  os.remove(tmp_input)
  os.remove(tmp_output)
  os.remove(tmp_error)

  return exit_code, output, error
end

local biome_configs = {
  'biome.json', 'biome.jsonc', '.biome.json', '.biome.jsonc',
}

local function has_file(dir, names)
  for _, name in ipairs(names) do
    if vim.fn.filereadable(dir .. '/' .. name) == 1 then
      return true
    end
  end
  return false
end

-- Whether a project has a biome config, looking in the file's directory and
-- its parents.
function util.has_biome_config(file)
  for dir in vim.fs.parents(file) do
    if has_file(dir, biome_configs) then
      return true
    end
  end
  return false
end

-- Resolves a file's prettier config with the project's own prettier, which
-- understands every config format and the overrides section.
local prettier_resolver = [[
const { createRequire } = require('module');
const path = require('path');
const file = process.argv[1];
const prettier = createRequire(path.join(path.dirname(file), 'noop.js'))('prettier');
prettier.resolveConfig(file).then((config) => console.log(JSON.stringify(config)));
]]

local bool = { [true] = 'true', [false] = 'false' }

-- Prettier option -> biome flag, with a map from prettier's values to biome's
-- (or none to pass the value through).
local prettier_options = {
  { 'tabWidth',        '--indent-width' },
  { 'printWidth',      '--line-width' },
  { 'semi',            '--semicolons',                       { [true] = 'always', [false] = 'as-needed' } },
  { 'singleQuote',     '--javascript-formatter-quote-style', { [true] = 'single', [false] = 'double' } },
  { 'jsxSingleQuote',  '--jsx-quote-style',                  { [true] = 'single', [false] = 'double' } },
  { 'quoteProps',      '--quote-properties',                 { ['as-needed'] = 'as-needed', preserve = 'preserve' } },
  { 'trailingComma',   '--trailing-commas',                  { all = 'all', es5 = 'es5', none = 'none' } },
  { 'bracketSpacing',  '--bracket-spacing',                  bool },
  { 'bracketSameLine', '--bracket-same-line',                bool },
  { 'arrowParens',     '--arrow-parentheses',                { always = 'always', avoid = 'as-needed' } },
  { 'endOfLine',       '--line-ending',                      { lf = 'lf', crlf = 'crlf', cr = 'cr' } },
  { 'proseWrap',       '--md-formatter-prose-wrap',          { always = 'always', never = 'never', preserve = 'preserve' } },
}

-- Returns biome flags matching the prettier config that applies to a file, or
-- nil if the project has none.
function util.prettier_flags(file)
  local result = vim.system({ 'node', '-e', prettier_resolver, file }, { text = true }):wait()
  if result.code ~= 0 then
    return nil
  end
  local ok, config = pcall(vim.json.decode, result.stdout)
  if not ok or type(config) ~= 'table' then
    return nil
  end

  -- Prettier indents with spaces unless told otherwise, biome with tabs.
  local flags = { '--indent-style=' .. (config.useTabs and 'tab' or 'space') }
  for _, option in ipairs(prettier_options) do
    local key, flag, values = option[1], option[2], option[3]
    local value = config[key]
    if value ~= nil then
      if values then
        value = values[value]
      elseif type(value) == 'number' then
        value = string.format('%d', value)
      end
      if value ~= nil then
        table.insert(flags, flag .. '=' .. value)
      end
    end
  end
  return flags
end

-- Returns the project's own copy of an npm binary if there is one, otherwise
-- the name to be looked up on the PATH.
function util.find_bin(name, file)
  for dir in vim.fs.parents(file) do
    local path = dir .. '/node_modules/.bin/' .. name
    if vim.fn.executable(path) == 1 then
      return vim.fn.shellescape(path)
    end
  end
  return name
end

function util.bootstrap_lazy()
  local lazypath = vim.fn.stdpath('data') .. '/lazy/lazy.nvim'
  if not (vim.uv or vim.loop).fs_stat(lazypath) then
    vim.fn.system({
      'git',
      'clone',
      '--filter=blob:none',
      'https://github.com/folke/lazy.nvim.git',
      '--branch=stable', -- latest stable release
      lazypath,
    })
  end
  vim.opt.rtp:prepend(lazypath)
end

return util
