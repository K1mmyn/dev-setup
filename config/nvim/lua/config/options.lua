-- OPTIONS
local set = vim.opt

--line nums
set.relativenumber = true
set.number = true

-- indentation and tabs
set.tabstop = 4
set.shiftwidth = 4
set.autoindent = true
set.expandtab = true

-- search settings
set.ignorecase = true
set.smartcase = true

-- appearance
set.termguicolors = true
set.background = "dark"
set.signcolumn = "yes"

-- cursor line
set.cursorline = false

-- 80th column
set.colorcolumn = ""

-- clipboard
set.clipboard:append("unnamedplus")

-- backspace
set.backspace = "indent,eol,start"

-- split windows
set.splitbelow = true
set.splitright = true

-- dw/diw/ciw works on full-word
set.iskeyword:append("-")

-- keep cursor at least 8 rows from top/bot
set.scrolloff = 8

-- undo dir settings
set.swapfile = false
set.backup = false
set.undodir = os.getenv("HOME") .. "/.vim/undodir"
set.undofile = true

-- incremental search
set.incsearch = true

-- faster cursor hold
set.updatetime = 50

-- Flash the cursor line after moving
vim.api.nvim_create_autocmd("CursorMoved", {
    group = vim.api.nvim_create_augroup("FlashCursorLine", { clear = true }),
    callback = function()
        local win = vim.api.nvim_get_current_win()
        local move = vim.uv.hrtime()

        vim.w[win].cursorline_move = move
        vim.wo[win].cursorline = true

        vim.defer_fn(function()
            if vim.api.nvim_win_is_valid(win) and vim.w[win].cursorline_move == move then
                vim.wo[win].cursorline = false
            end
        end, 300)
    end,
})
