-- Mason manages binaries; clangd is configured independently of Mason/cmp availability.
require('clangd_setup').setup()

local ok, mason = pcall(require, 'mason')
if ok then
    mason.setup({
        ui = { icons = { package_installed = "✓", package_pending = "➜", package_uninstalled = "✗" } },
    })
    local has_bridge, bridge = pcall(require, 'mason-lspconfig')
    if has_bridge then
        -- Preserve automatic setup for other installed servers.
        bridge.setup({ automatic_enable = { exclude = { 'clangd' } } })
    end
end

vim.keymap.set('n', '[d', function() vim.diagnostic.jump({ count = -1, float = true }) end, { silent = true })
vim.keymap.set('n', ']d', function() vim.diagnostic.jump({ count = 1, float = true }) end, { silent = true })

-- -- Mason manages binaries; clangd is configured independently of Mason/cmp availability.
-- require('clangd_setup').setup()
--
-- -- Harper and Codebook currently communicate in UTF-16. rust-analyzer supports
-- -- UTF-16 as part of LSP position-encoding negotiation, so advertise the shared
-- -- encoding for Rust buffers instead of leaving three attached clients split
-- -- between UTF-8 and UTF-16.
-- local rust_config = vim.lsp.config.rust_analyzer
-- local rust_on_attach = rust_config.on_attach
-- vim.lsp.config('rust_analyzer', {
--     capabilities = {
--         general = { positionEncodings = { 'utf-16' } },
--     },
--     settings = {
--         ['rust-analyzer'] = {
--             inlayHints = {
--                 typeHints = { enable = true },
--                 parameterHints = { enable = true },
--                 chainingHints = { enable = true },
--                 genericParameterHints = {
--                     const = { enable = true },
--                 },
--             },
--         },
--     },
--     on_attach = function(client, bufnr)
--         if rust_on_attach then rust_on_attach(client, bufnr) end
--         local opts = { silent = true, buffer = bufnr }
--         vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
--         vim.keymap.set('n', 'gi', vim.lsp.buf.implementation, opts)
--     end,
-- })
--
-- -- Config callbacks are run from inside Neovim's attach sequence. Use the
-- -- completed LspAttach event for feature activation and its actual buffer,
-- -- independently of which window happens to be current by then.
-- local rust_hint_group = vim.api.nvim_create_augroup('RustNativeInlayHints', { clear = true })
-- vim.api.nvim_create_autocmd('LspAttach', {
--     group = rust_hint_group,
--     callback = function(args)
--         local bufnr, client_id = args.buf, args.data.client_id
--         vim.schedule(function()
--             if not vim.api.nvim_buf_is_valid(bufnr) then return end
--             local client = vim.lsp.get_client_by_id(client_id)
--             if not client or client.name ~= 'rust_analyzer' then return end
--             if client:supports_method('textDocument/inlayHint', bufnr) then
--                 require('clangd_setup').set_hints(bufnr,
--                     vim.b[bufnr].lsp_inlay_hints ~= false)
--             end
--         end)
--     end,
-- })
--
-- -- qmljs is a Tree-sitter parser name, not a filetype known to this Neovim.
-- vim.lsp.config('qmlls', { filetypes = { 'qml' } })
--
-- local ok, mason = pcall(require, 'mason')
-- if ok then
--     mason.setup({
--         ui = { icons = { package_installed = "✓", package_pending = "➜", package_uninstalled = "✗" } },
--     })
--     local has_bridge, bridge = pcall(require, 'mason-lspconfig')
--     if has_bridge then
--         -- Preserve automatic setup for other installed servers.
--         bridge.setup({ automatic_enable = { exclude = { 'clangd', 'wc_ls' } } })
--     end
-- end
--
-- vim.keymap.set('n', '[d', function() vim.diagnostic.jump({ count = -1, float = true }) end, { silent = true })
-- vim.keymap.set('n', ']d', function() vim.diagnostic.jump({ count = 1, float = true }) end, { silent = true })
