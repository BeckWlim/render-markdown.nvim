-- Source editing is persistent, even when old automatic-entry events are queued.
local renderer = require('render-markdown')
local preview = require('render-markdown.preview')
local original = vim.api.nvim_get_current_buf()
renderer.setup({ preview = { condition = function() return true end, mermaid = { enabled = false } } })
local source = vim.api.nvim_create_buf(true, false)
vim.api.nvim_set_current_buf(source)
vim.api.nvim_buf_set_lines(source, 0, -1, false, { '# Manual render', '', 'alpha beta', '' })
vim.bo[source].filetype = 'markdown'
assert(vim.wait(300, function() return preview.get(vim.api.nvim_get_current_buf()) == source end, 5),
    'Initial automatic preview stopped working')
local display = vim.api.nvim_get_current_buf()
local window = vim.api.nvim_get_current_win()
vim.keymap.set('n', '<Space>mp', renderer.preview, { buffer = source })
for _, keys in ipairs({ 'iX<Esc>', 'RX<Esc>', 'cwX<Esc>', 'x', 'd<Esc>', 'i<Esc>' }) do
    vim.api.nvim_win_set_cursor(window, { 3, 0 })
    -- Queue automatic entry before the edit switches buffers.
    vim.api.nvim_exec_autocmds('TextChanged', { buffer = source })
    vim.api.nvim_feedkeys(vim.keycode(keys), 'xt', false)
    vim.wait(20)
    assert(vim.api.nvim_get_current_buf() == source, 'Edit reopened preview: ' .. keys)
    -- Window re-entry, source changes, and Normal-mode transitions cannot undo the choice.
    for _, event in ipairs({ 'BufWinEnter', 'WinEnter', 'TextChanged' }) do
        vim.api.nvim_exec_autocmds(event, { buffer = source })
    end
    vim.api.nvim_exec_autocmds('ModeChanged', { pattern = 'i:n' })
    vim.wait(20)
    assert(vim.api.nvim_get_current_buf() == source, 'An automatic event reopened preview: ' .. keys)
    vim.api.nvim_feedkeys(vim.keycode('<Space>mp'), 'xt', false)
    assert(vim.api.nvim_get_current_buf() == display, 'Manual render failed: ' .. keys)
    assert(not vim.b[source].markdown_preview_disabled, 'Manual render retained source suppression')
end
vim.api.nvim_win_set_cursor(window, { 4, 0 })
vim.api.nvim_feedkeys('x', 'xt', false)
vim.wait(20)
assert(vim.api.nvim_get_current_buf() == source, 'No-op edit reopened preview')
renderer.preview()
assert(vim.api.nvim_get_current_buf() == display, 'No-op edit broke manual render')
vim.api.nvim_set_current_buf(original)
vim.api.nvim_buf_delete(source, { force = true })
