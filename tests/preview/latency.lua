local renderer = require('render-markdown')
local preview = require('render-markdown.preview')
local ui = require('render-markdown.core.ui')
local original = vim.api.nvim_get_current_buf()
renderer.setup({ debounce = 1000,
    preview = { condition = function() return true end, auto_open = false, mermaid = { enabled = false } } })
local source = vim.api.nvim_create_buf(true, false)
vim.api.nvim_set_current_buf(source)
local original_numberwidth = vim.wo.numberwidth
vim.api.nvim_buf_set_lines(source, 0, -1, false, { '# Frame', '', '```text', 'body', '```', '', 'tail' })
vim.bo[source].filetype = 'markdown'
local display = preview.open(source)
assert(vim.wo.numberwidth >= 3, 'Initial preview did not reserve room for wrapped rows')
assert(ui.get(display).n > 0, 'Initial frame exposed text before decorations')
local previous_renders = ui.get(display).n
vim.api.nvim_buf_set_lines(source, 6, 7, false, { 'edited tail' })
preview.refresh(source)
assert(ui.get(display).n > previous_renders, 'Committed frame deferred its decorations')
assert(#vim.api.nvim_buf_get_extmarks(display, ui.ns, 0, -1, {}) > 0,
    'Committed frame temporarily lost all decorations')
preview.toggle()
assert(vim.wo.numberwidth == original_numberwidth, 'Source number gutter was not restored')

-- Point queries must select the containing inline tree without rescanning all
-- sibling injection regions for every tree in a long document.
local lines = {}
for index = 1, 300 do
    vim.list_extend(lines, { 'paragraph ' .. index .. ' [label](target.md)', '' })
end
vim.api.nvim_buf_set_lines(source, 0, -1, false, lines)
local parser = vim.treesitter.get_parser(source, 'markdown')
parser:parse(true)
local language_tree = require('vim.treesitter.languagetree')
local original_contains = language_tree.contains
local region_scans = 0
language_tree.contains = function(self, range)
    region_scans = region_scans + 1
    return original_contains(self, range)
end
local succeeded, result = pcall(require('render-markdown.preview.interaction').visible_position,
    source, { 599, #lines[599] - 2 })
language_tree.contains = original_contains
assert(succeeded, result)
assert(result[1] == 599 and result[2] < #lines[599] - 2, 'Distant link lost its visible label')
assert(region_scans < 10, 'Point lookup rescanned all injection regions for each tree')
vim.api.nvim_set_current_buf(original)
vim.api.nvim_buf_delete(source, { force = true })

local projection = require('render-markdown.preview.projection')
local function rows(texts)
    local result = {}
    for index, text in ipairs(texts) do
        result[index] = { chunks = { { text } }, source_row = index - 1, identity = true }
    end
    return result
end
for _, case in ipairs({
    { {}, { 'first', 'last' } },
    { { 'first', 'last' }, {} },
    { { 'a', 'b' }, { 'a', 'new', 'b' } },
    { { 'a', 'old', 'b' }, { 'a', 'b' } },
    { { 'a', 'old', 'b', 'old', 'z' }, { 'a', 'new', 'b', 'new', 'z' } },
    { { 'a', 'b', 'z' }, { 'a', 'b', 'z' } },
}) do
    local previous_rows, next_rows = rows(case[1]), rows(case[2])
    local patched = vim.deepcopy(previous_rows)
    local ranges = projection.changed_ranges(previous_rows, next_rows)
    for index = #ranges, 1, -1 do
        local range = ranges[index]
        for _ = 1, range.old_count do table.remove(patched, range.old_start + 1) end
        for offset = range.new_count, 1, -1 do
            table.insert(patched, range.old_start + 1, next_rows[range.new_start + offset])
        end
    end
    for index, row in ipairs(patched) do
        assert(vim.deep_equal(row.chunks, next_rows[index].chunks), 'Trimmed patch changed row content')
    end
    assert(#patched == #next_rows, 'Trimmed patch changed the frame size')
end
