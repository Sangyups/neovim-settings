return {
    {
        "neovim/nvim-lspconfig",
        event = { "BufReadPre", "BufNewFile" },
        dependencies = {
            "saghen/blink.cmp",
            {
                "antosha417/nvim-lsp-file-operations",
                dependencies = { "nvim-tree/nvim-tree.lua" },
                config = true,
            },
            { "j-hui/fidget.nvim", config = true },
            "mason-org/mason-lspconfig.nvim",
        },
        config = function()
            local keymap = vim.keymap -- for conciseness

            local border = "rounded"

            local function center_cursor()
                vim.cmd("normal! zz")
            end

            -- Telescope LSP pickers jump straight to a single result through show_document,
            -- which has no post-jump hook, so center there.
            local show_document = vim.lsp.util.show_document
            ---@diagnostic disable-next-line: duplicate-set-field
            vim.lsp.util.show_document = function(location, position_encoding, show_opts)
                local jumped = show_document(location, position_encoding, show_opts)
                if jumped and (show_opts or {}).focus ~= false then
                    center_cursor()
                end
                return jumped
            end

            local function telescope_lsp(picker)
                return function()
                    require("telescope.builtin")[picker]({
                        attach_mappings = function()
                            require("telescope.actions.set").select:enhance({ post = center_cursor })
                            return true
                        end,
                    })
                end
            end

            vim.api.nvim_create_autocmd("LspAttach", {
                group = vim.api.nvim_create_augroup("UserLspConfig", {}),
                callback = function(ev)
                    local opts = { buffer = ev.buf, noremap = true, silent = true }
                    local severity = vim.diagnostic.severity
                    vim.diagnostic.config({
                        float = {
                            border = border,
                            severity_sort = true,
                        },
                        underline = true,
                        severity_sort = true,
                        virtual_text = true,
                        signs = {
                            text = {
                                [severity.ERROR] = " ",
                                [severity.WARN] = " ",
                                [severity.HINT] = "󰠠 ",
                                [severity.INFO] = " ",
                            },
                        },
                    })

                    -- Keep inlay hints disabled on buffers with jdtls attached for the Neovim crash workaround:
                    -- https://github.com/neovim/neovim/issues/36318.
                    local has_jdtls = #vim.lsp.get_clients({ bufnr = ev.buf, name = "jdtls" }) > 0
                    vim.lsp.inlay_hint.enable(not has_jdtls, { bufnr = ev.buf })

                    -- set keybinds
                    opts.desc = "Show LSP references"
                    keymap.set("n", "gr", telescope_lsp("lsp_references"), opts) -- show definition, references

                    opts.desc = "Go to declaration"
                    keymap.set("n", "gD", vim.lsp.buf.declaration, opts) -- go to declaration

                    opts.desc = "Show LSP definitions"
                    keymap.set("n", "gd", telescope_lsp("lsp_definitions"), opts) -- show lsp definitions

                    opts.desc = "Show LSP implementations"
                    keymap.set("n", "gi", telescope_lsp("lsp_implementations"), opts) -- show lsp implementations

                    opts.desc = "Show LSP type definitions"
                    keymap.set("n", "gt", telescope_lsp("lsp_type_definitions"), opts) -- show lsp type definitions

                    opts.desc = "See available code actions"
                    keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, opts) -- see available code actions, in visual mode will apply to selection

                    opts.desc = "Smart rename"
                    keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts) -- smart rename

                    opts.desc = "Show buffer diagnostics"
                    keymap.set("n", "<leader>D", "<cmd>Telescope diagnostics bufnr=0<CR>", opts) -- show  diagnostics for file

                    opts.desc = "Show line diagnostics"
                    keymap.set("n", "<leader>d", vim.diagnostic.open_float, opts) -- show diagnostics for line

                    opts.desc = "Go to previous vim.diagnostic"
                    keymap.set("n", "[d", function()
                        vim.diagnostic.jump({ count = -1, float = true })
                    end, opts) -- jump to previous diagnostic in buffer

                    opts.desc = "Go to next vim.diagnostic"
                    keymap.set("n", "]d", function()
                        vim.diagnostic.jump({ count = 1, float = true })
                    end, opts) -- jump to next diagnostic in buffer

                    opts.desc = "Show documentation for what is under cursor"
                    keymap.set("n", "K", function()
                        vim.lsp.buf.hover({ border = border })
                    end, opts) -- show documentation for what is under cursor

                    opts.desc = "Show documentation for what is under cursor(Insert Mode)"
                    keymap.set({ "i", "n" }, "<C-q>", function()
                        vim.lsp.buf.signature_help({ border = border })
                    end, opts) -- show documentation for what is under cursor
                end,
            })

            -- used to enable autocompletion (assign to every lsp server config)
            local capabilities = vim.tbl_deep_extend(
                "force",
                require("blink.cmp").get_lsp_capabilities(),
                require("lsp-file-operations").default_capabilities()
            )

            vim.lsp.config("*", { capabilities = capabilities })

            vim.lsp.enable("gleam")
        end,
    },
}
