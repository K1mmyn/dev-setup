local codex = require("codex")

codex.setup({
    keymaps     = {
        toggle = nil,
        quit = "<C-q>",
    },
    border      = "rounded",
    width       = 0.8,
    height      = 0.8,
    model       = nil,
    autoinstall = true,
    panel       = false,
    use_buffer  = false,
})

vim.keymap.set({ "n", "t" }, "<leader>cl", function() codex.toggle() end)
