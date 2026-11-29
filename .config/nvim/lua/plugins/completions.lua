return {
  {
    'L3MON4D3/LuaSnip',
    version = false,
  },
  {
    'hrsh7th/nvim-cmp',
    version = false,
    Event = 'InsertEnter',
    config = function()
      local cmp = require('cmp')
      local luasnip = require('luasnip')

      cmp.setup({
        snippet = {
          expand = function(args)
            if not luasnip then
              return
            end
            luasnip.lsp_expand(args.body)
          end,
        },
        mapping = cmp.mapping.preset.insert({
          ['<Tab>'] = cmp.mapping(function(fallback)
            if cmp.visible() then
              local entry = cmp.get_selected_entry()
              if not entry then
                cmp.select_next_item({ behavior = cmp.SelectBehavior.Select })
              end
              cmp.confirm()
            else
              fallback()
            end
          end, { 'i', 's' }),
        }),
        sources = cmp.config.sources({
          { name = 'nvim_lsp', keyword_length = 1 },
          { name = 'buffer',   keyword_length = 2 },
          { name = 'path',     keyword_length = 3 },
          { name = 'lazydev',  group_index = 0 },
        }),
      })
    end,
  },
  {
    'neovim/nvim-lspconfig',
    version = false,
    dependencies = { 'hrsh7th/cmp-nvim-lsp' },
    config = function()
      local capabilities = require('cmp_nvim_lsp').default_capabilities()

      vim.api.nvim_create_autocmd('LspAttach', {
        callback = function(args)
          local bufopts = { noremap = true, silent = true, buffer = args.buf }
          vim.keymap.set('n', 'K', vim.lsp.buf.hover, bufopts)
          vim.keymap.set('n', 'gd', vim.lsp.buf.definition, bufopts)
          vim.keymap.set('n', 'gD', vim.lsp.buf.declaration, bufopts)
          vim.keymap.set('n', 'gr', vim.lsp.buf.references, bufopts)
          vim.keymap.set('n', 'gI', vim.lsp.buf.implementation, bufopts)
          vim.keymap.set('n', 'gt', vim.lsp.buf.type_definition, bufopts)
          vim.keymap.set('n', '<leader>s', vim.lsp.buf.signature_help, bufopts)
          vim.keymap.set('n', '<leader>r', vim.lsp.buf.rename, bufopts)
          vim.keymap.set('n', '<leader>a', vim.lsp.buf.code_action, bufopts)
          vim.keymap.set('n', '<leader>d', vim.diagnostic.open_float, bufopts)
        end,
      })

      vim.lsp.enable('ts_ls')
      -- mise keeps packages apart, so ts_ls needs to be told where to find
      -- TypeScript for projects that do not have their own.
      local ts_lib = require('util').mise_typescript_lib()
      vim.lsp.config('ts_ls', {
        capabilities = capabilities,
        init_options = ts_lib and { tsserver = { fallbackPath = ts_lib } } or nil,
      })

      vim.lsp.enable('pyright')
      vim.lsp.config('pyright', { capabilities = capabilities })

      vim.lsp.enable('lua_ls')
      vim.lsp.config('lua_ls', { capabilities = capabilities })

      vim.lsp.enable('astro')
      vim.lsp.config('astro', { capabilities = capabilities })

      vim.lsp.enable('rust_analyzer')
      vim.lsp.config('rust_analyzer', { capabilities = capabilities })

      vim.lsp.enable('csharp_ls')
      vim.lsp.config('csharp_ls', { capabilities = capabilities })
    end,
    ft = { 'typescript', 'typescriptreact', 'javascript', 'javascriptreact', 'python', 'lua', 'astro', 'rust', 'cs' },
  },
}
