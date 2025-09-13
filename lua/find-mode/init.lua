local M = {}
local default_options = {
}

---@class find-mode.Options

---@type find-mode.Options
M.opts = default_options

local extmark_namespace = vim.api.nvim_create_namespace('find-mode')

---Go to file, line, and column under the cursor
---@param opts? find-mode.Options
M.enter_find_mode = function(opts)
    opts = opts or {}
    local options = vim.tbl_deep_extend("keep", opts, M.opts)

    local buffer = ""
    local enter = vim.api.nvim_replace_termcodes("<cr>", true, true, true)
    local backspace = vim.api.nvim_replace_termcodes("<bs>", true, true, true)
    local escape = vim.api.nvim_replace_termcodes("<esc>", true, true, true)
    local cancel = vim.api.nvim_replace_termcodes("<c-c>", true, true, true)

    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)

    vim.g.libmodalActiveModeName = "FindMode"

    -- Initial redraw to get the correct cursor line
    vim.defer_fn(function()
        vim.api.nvim__redraw({ buf = 0, flush = true, statusline = true })
    end, 100)

    -- Add initial extmark to every line
    for index, _ in ipairs(lines) do
        vim.api.nvim_buf_set_extmark(0, extmark_namespace, index - 1, 0,
            {
                virt_text = { { buffer } },
                line_hl_group = "FindModeLine",
                strict = false
            })
    end

    while true do
        -- Subsequent redraws
        vim.api.nvim__redraw({ buf = 0, flush = true, statusline = true })

        local character = vim.fn.getchar(-1, { number = false })

        if character == escape or character == cancel then
            print("Exited")

            vim.api.nvim_buf_clear_namespace(0, extmark_namespace, 0, -1)
            vim.g.libmodalActiveModeName = nil

            return
        elseif character == backspace then
            buffer = buffer:sub(1, -2)
        else
            buffer = buffer .. character
        end

        local matching_lines = {}

        vim.api.nvim_buf_clear_namespace(0, extmark_namespace, 0, -1)

        for index, line in ipairs(lines) do
            if string.find(line, buffer, 1, true) then
                table.insert(matching_lines, index)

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
            vim.api.nvim_win_set_cursor(0, { matching_lines[1], 1 })

            vim.api.nvim_feedkeys(enter, "m", false)
            vim.defer_fn(M.enter_find_mode, 100)

            vim.g.libmodalActiveModeName = nil
            vim.api.nvim_buf_clear_namespace(0, extmark_namespace, 0, -1)

            return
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
