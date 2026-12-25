-- disable netrw at the very start of your init.lua
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- optionally enable 24-bit colour
vim.opt.termguicolors = true


---@type nvim_tree.config
local config = {
    sort = {
        sorter = "case_sensitive",
    },
    view = {
        width = 30,
    },
    renderer = {
        group_empty = true,
    },
    filters = {
        dotfiles = true,
    },
    actions = {
        open_file = {
            quit_on_open = true, -- Automatically closes the tree when you open a file
        },
    },
}

local nvtree = require("nvim-tree").setup(config)

vim.keymap.set('n', '<leader>cd', ':NvimTreeToggle<CR>', { silent = true, desc = 'Toggle file explorer' })
