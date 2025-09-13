local M = {}
local default_options = {
}

---@class find-mode.Options

---@type find-mode.Options
M.opts = default_options

local extmark_namespace = vim.api.nvim_create_namespace('find-mode')
local enter = vim.api.nvim_replace_termcodes("<cr>", true, true, true)
local backspace = vim.api.nvim_replace_termcodes("<bs>", true, true, true)
local escape = vim.api.nvim_replace_termcodes("<esc>", true, true, true)
local cancel = vim.api.nvim_replace_termcodes("<c-c>", true, true, true)

-- TODO: Give the match a class
local function do_enter(match)
    vim.api.nvim_win_set_cursor(0, { match.line, 1 })

    vim.api.nvim_feedkeys(enter, "m", false)
    vim.defer_fn(M.enter_find_mode, 100)

    vim.g.libmodalActiveModeName = nil
    vim.api.nvim_buf_clear_namespace(0, extmark_namespace, 0, -1)
end

---Go to file, line, and column under the cursor
---@param opts? find-mode.Options
M.enter_find_mode = function(opts)
    opts = opts or {}
    local options = vim.tbl_deep_extend("keep", opts, M.opts)

    local buffer = ""

    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)

    vim.g.libmodalActiveModeName = "FindMode"

    -- Initial redraw to get the correct cursor line
    vim.defer_fn(function()
        vim.api.nvim__redraw({ buf = 0, flush = true, statusline = true })
    end, 100)

    while true do
        local matching_lines = {}

        vim.api.nvim_buf_clear_namespace(0, extmark_namespace, 0, -1)

        for index, line in ipairs(lines) do
            if string.find(line, buffer, 1, true) then
                table.insert(matching_lines, { line = index, length = #line })

                local text = ""
                if #buffer > 0 then
                    text = " " .. buffer .. " "
                end

                vim.api.nvim_buf_set_extmark(0, extmark_namespace, index - 1, 0,
                    {
                        virt_text = { { text, "FindModeMatch" } },
                        virt_text_pos = "eol",
                        line_hl_group = "FindModeLine",
                        strict = false
                    })
            end
        end

        if #matching_lines == 1 then
            do_enter(matching_lines[1])
            return
        end

        vim.api.nvim__redraw({ buf = 0, flush = true, statusline = true })

        local character = vim.fn.getchar(-1, { number = false })

        if character == escape or character == cancel then
            print("Exited")

            vim.api.nvim_buf_clear_namespace(0, extmark_namespace, 0, -1)
            vim.g.libmodalActiveModeName = nil

            return
        elseif character == backspace then
            buffer = buffer:sub(1, -2)
        elseif character == enter then
            if #matching_lines > 0 then
                local shortest_match = matching_lines[1]

                for _, matching_line in ipairs(matching_lines) do
                    if matching_line.length < shortest_match.length then
                        shortest_match = matching_line
                    end
                end

                do_enter(shortest_match)
                return
            end
        else
            buffer = buffer .. character
        end
    end
end

---@param opts? find-mode.Options
M.setup = function(opts)
    opts = opts or {}
    M.opts = vim.tbl_deep_extend("keep", opts, default_options)

    vim.api.nvim_create_user_command("FindMode", M.enter_find_mode,
        { desc = "Enter find mode", force = false })
end

return M
