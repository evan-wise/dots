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

local prettier_configs = {
  '.prettierrc', '.prettierrc.json', '.prettierrc.json5', '.prettierrc.yaml',
  '.prettierrc.yml', '.prettierrc.toml', '.prettierrc.js', '.prettierrc.mjs',
  '.prettierrc.cjs', '.prettierrc.ts', '.prettierrc.mts', '.prettierrc.cts',
  'prettier.config.js', 'prettier.config.mjs', 'prettier.config.cjs',
  'prettier.config.ts', 'prettier.config.mts', 'prettier.config.cts',
}

local function has_file(dir, names)
  for _, name in ipairs(names) do
    if vim.fn.filereadable(dir .. '/' .. name) == 1 then
      return true
    end
  end
  return false
end

local function has_prettier_key(dir)
  local package_file = io.open(dir .. '/package.json', 'r')
  if package_file == nil then
    return false
  end
  local content = package_file:read('*a')
  package_file:close()

  local ok, package = pcall(vim.json.decode, content)
  return ok and type(package) == 'table' and package.prettier ~= nil
end

-- Returns the formatter for a file, and whether a config for it was found. The
-- closest config wins, with biome taking precedence within a directory.
function util.find_formatter(file)
  for dir in vim.fs.parents(file) do
    if has_file(dir, biome_configs) then
      return 'biome', true
    end
    if has_file(dir, prettier_configs) or has_prettier_key(dir) then
      return 'prettier', true
    end
  end
  return 'biome', false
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

-- Returns the lib directory of the TypeScript installed by mise, or nil.
function util.mise_typescript_lib()
  if vim.fn.executable('mise') == 0 then
    return nil
  end
  local result = vim.system({ 'mise', 'where', 'npm:typescript' }, { text = true })
      :wait()
  if result.code ~= 0 then
    return nil
  end
  local root = vim.trim(result.stdout)
  -- The layout depends on which package manager mise installed it with.
  for _, path in ipairs({ '/node_modules', '/lib/node_modules' }) do
    local lib = root .. path .. '/typescript/lib'
    if vim.fn.isdirectory(lib) == 1 then
      return lib
    end
  end
  return nil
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
