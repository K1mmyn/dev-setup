require("diffview").setup({
    enhanced_diff_hl = true,
    use_icons = true,
    view = {
        default = { layout = "diff2_horizontal" },
        merge_tool = {
            layout = "diff4_mixed",
            disable_diagnostics = true,
        },
    },
})

local function toggle_diffview(cmd)
    if next(require("diffview.lib").views) == nil then
        vim.cmd(cmd)
    else
        vim.cmd("DiffviewClose")
    end
end

-- Optional: creates an actual :DiffviewToggle command
vim.api.nvim_create_user_command("DiffviewToggle", function()
    toggle_diffview("DiffviewOpen")
end, {})

-- Keybinds (pressing again closes Diffview)
vim.keymap.set("n", "<leader>gv", function() toggle_diffview("DiffviewOpen") end, { desc = "Toggle diff view" })
vim.keymap.set("n", "<leader>gh", function() toggle_diffview("DiffviewFileHistory %") end,
    { desc = "Toggle file history" })
vim.keymap.set("n", "<leader>gb", function() toggle_diffview("DiffviewOpen origin/HEAD...HEAD --imply-local") end,
    { desc = "Toggle branch changes" })
