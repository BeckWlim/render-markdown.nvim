-- Run with: nvim --headless -u NONE -i NONE -l tests/preview/run.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.opt.runtimepath:append(vim.fn.getcwd() .. '/after')
vim.o.hidden = true
vim.api.nvim_buf_set_name(0, 'preview-test-origin')

for _, path in ipairs({
    'tests/preview/contexts.lua',
    'tests/preview/features.lua',
    'tests/preview/source_map.lua',
    'tests/preview/table/cells.lua',
    'tests/preview/table/rendering.lua',
    'tests/preview/mermaid.lua',
    'tests/preview/jumps.lua',
    'tests/preview/quit.lua',
    'tests/preview/preview.lua',
    'tests/preview/editing.lua',
    'tests/preview/manual.lua',
    'tests/preview/api.lua',
    'tests/preview/rendering.lua',
    'tests/preview/refresh.lua',
    'tests/preview/latency.lua',
    'tests/preview/queries.lua',
    'tests/preview/interaction.lua',
    'tests/preview/configuration.lua',
    'tests/preview/link_motion.lua',
    'tests/preview/native.lua',
    'tests/preview/windows.lua',
    'tests/preview/diff.lua',
}) do
    dofile(path)
end
vim.api.nvim_out_write('Projected preview tests passed\n')
