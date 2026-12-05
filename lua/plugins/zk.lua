return {
    {
        "zk-org/zk-nvim",
        name = "zk",
        -- Use `config` instead of `opts` so we can register custom commands
        -- and keymaps after setup runs.
        config = function()
            local zk = require("zk")
            local zk_api = require("zk.api")
            local commands = require("zk.commands")
            local zk_util = require("zk.util")
            local telescope = require("telescope.builtin")

            -- ── Core setup ───────────────────────────────────────────────────────
            zk.setup({
                -- Picker used by built-in commands (ZkNotes, ZkTags, …)
                picker = "telescope",

                lsp = {
                    config = {
                        name = "zk",
                        cmd = { "zk", "lsp" },
                        filetypes = { "markdown" },

                        -- Buffer-local keymaps – only active inside a zk notebook
                        on_attach = function(_, bufnr)
                            local opts = { buffer = bufnr, noremap = true, silent = true }

                            -- Navigate links
                            vim.keymap.set(
                                "n",
                                "<CR>",
                                "<Cmd>ZkLinks<CR>",
                                vim.tbl_extend("force", opts, { desc = "zk: links in note" })
                            )

                            vim.keymap.set(
                                "n",
                                "<BS>",
                                "<Cmd>ZkBacklinks<CR>",
                                vim.tbl_extend("force", opts, { desc = "zk: backlinks to note" })
                            )

                            -- Open / peek linked note under cursor
                            vim.keymap.set(
                                "n",
                                "gd",
                                vim.lsp.buf.definition,
                                vim.tbl_extend("force", opts, { desc = "zk: go to linked note" })
                            )

                            -- Insert a link to another note while in normal mode
                            vim.keymap.set(
                                "n",
                                "<leader>zi",
                                "<Cmd>ZkInsertLink<CR>",
                                vim.tbl_extend("force", opts, { desc = "zk: [i]nsert link" })
                            )
                        end,
                    },

                    auto_attach = {
                        enabled = true,
                    },
                },
            })

            -- ── Custom commands ───────────────────────────────────────────────────
            commands.add("ZkNewZettel", function()
                zk_api.new(vim.env.ZK_NOTEBOOK_DIR, { dir = ".", dryRun = true }, function(err, draft)
                    assert(err == nil, tostring(err))

                    local buffer = vim.fn.bufadd(draft.path)
                    vim.fn.bufload(buffer)
                    local draft_lines = vim.split(draft.content:gsub("\n$", ""), "\n", { plain = true })
                    vim.api.nvim_buf_set_lines(buffer, 0, -1, false, draft_lines)
                    vim.bo[buffer].modified = false
                    local width = math.floor(vim.o.columns * 0.8)
                    local height = math.floor(vim.o.lines * 0.7)
                    local window = vim.api.nvim_open_win(buffer, true, {
                        relative = "editor",
                        width = width,
                        height = height,
                        row = math.floor((vim.o.lines - height) / 2),
                        col = math.floor((vim.o.columns - width) / 2),
                        border = "rounded",
                        style = "minimal",
                    })
                    vim.api.nvim_win_set_cursor(window, { vim.api.nvim_buf_line_count(buffer), 0 })
                    vim.cmd.startinsert({ bang = true })
                end)
            end)

            -- Create a source note in `references/`
            commands.add("ZkNewReferenceNote", function(opts)
                opts = vim.tbl_extend("force", opts or {}, {
                    notebook_path = vim.env.ZK_NOTEBOOK_DIR,
                    dir = vim.env.ZK_NOTEBOOK_DIR,
                    group = "reference",
                })
                vim.ui.input({ prompt = "Reference note title: " }, function(input)
                    if not input or input == "" then
                        return
                    end
                    opts.title = input
                    zk.new(opts)
                end)
            end)

            -- Fuzzy-search files in the notebook's docs/ directory.
            commands.add("ZkBrowseDocs", function()
                local notebook_path = zk_util.resolve_notebook_path(0)
                local notebook_root = notebook_path and zk_util.notebook_root(notebook_path)

                if not notebook_root then
                    vim.notify("zk: could not resolve notebook root", vim.log.levels.WARN)
                    return
                end

                if vim.fn.isdirectory(notebook_root) == 0 then
                    vim.notify("zk: docs directory not found: " .. notebook_root, vim.log.levels.WARN)
                    return
                end

                telescope.live_grep({
                    cwd = notebook_root,
                    prompt_title = "Live Grep",
                })
            end)

            -- ── Global keymaps (<leader>z …) ─────────────────────────────────────
            local map = function(lhs, rhs, desc)
                vim.keymap.set("n", lhs, rhs, { noremap = true, silent = true, desc = "zk: " .. desc })
            end

            -- Note creation
            map("<leader>zn", "<Cmd>ZkNewZettel<CR>", "[n]ew zettel")
            map("<leader>zr", "<Cmd>ZkNewReferenceNote<CR>", "[r]eference note")

            -- Browsing
            map("<leader>zo", "<Cmd>ZkNotes<CR>", "[o]pen / search notes")
            map("<leader>zt", "<Cmd>ZkTags<CR>", "[t]ags picker")
            map("<leader>zb", "<Cmd>ZkBrowseDocs<CR>", "[b]rowse docs")
        end,
    },
}
