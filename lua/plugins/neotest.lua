return {
    "nvim-neotest/neotest",
    dependencies = {
        "nvim-neotest/nvim-nio",
        "nvim-lua/plenary.nvim",
        "nvim-treesitter/nvim-treesitter",
        { "fredrikaverpil/neotest-golang", version = "*" },
        "rcasia/neotest-java",
    },
    -- NeotestJava is defined by neotest-java; it must load through neotest to avoid a require loop.
    cmd = { "Neotest", "NeotestJava" },
    keys = {
        {
            "<leader>tt",
            function()
                require("neotest").run.run()
            end,
            desc = "Run nearest test",
        },
        {
            "<leader>tf",
            function()
                require("neotest").run.run(vim.fn.expand("%"))
            end,
            desc = "Run current file tests",
        },
        {
            "<leader>tl",
            function()
                require("neotest").run.run_last()
            end,
            desc = "Run last test",
        },
        {
            "<leader>tS",
            function()
                require("neotest").run.stop()
            end,
            desc = "Stop test run",
        },
        {
            "<leader>ts",
            function()
                require("neotest").summary.toggle()
            end,
            desc = "Toggle test summary",
        },
        {
            "<leader>to",
            function()
                require("neotest").output.open({ enter = true, auto_close = true })
            end,
            desc = "Show test output",
        },
        {
            "<leader>tO",
            function()
                require("neotest").output_panel.toggle()
            end,
            desc = "Toggle test output panel",
        },
        {
            "[T",
            function()
                require("neotest").jump.prev({ status = "failed" })
            end,
            desc = "Previous failed test",
        },
        {
            "]T",
            function()
                require("neotest").jump.next({ status = "failed" })
            end,
            desc = "Next failed test",
        },
    },
    config = function()
        -- neotest-java runs `java -jar junit-console.jar --classpath=...`, so the test classpath is not on the
        -- system classloader and ClassLoader.getSystemResource(...) returns null (e.g. capri-api ServiceTestBase).
        -- Launch ConsoleLauncher with a single -cp like surefire does. Keep the original command if the
        -- plugin internals (-jar arg, _classpath_file_arg) no longer look as expected.
        local CommandBuilder = require("neotest-java.command.junit_command_builder")
        local build_to_table = CommandBuilder.build_to_table
        CommandBuilder.build_to_table = function(self)
            local cmd = build_to_table(self)
            local cp = self._classpath_file_arg
            local jar_idx
            for i, arg in ipairs(cmd.args) do
                if arg == "-jar" then
                    jar_idx = i
                    break
                end
            end
            if not jar_idx or type(cp) ~= "string" or cp:sub(1, 1) == "@" then
                return cmd
            end
            local args = {}
            for i, arg in ipairs(cmd.args) do
                if i == jar_idx then
                    vim.list_extend(
                        args,
                        { "-cp", cmd.args[i + 1] .. ":" .. cp, "org.junit.platform.console.ConsoleLauncher" }
                    )
                elseif i ~= jar_idx + 1 and not vim.startswith(arg, "--classpath=") then
                    table.insert(args, arg)
                end
            end
            cmd.args = args
            return cmd
        end

        require("neotest").setup({
            floating = {
                border = "rounded",
            },
            adapters = {
                require("neotest-golang")({
                    -- gotestsum avoids corrupted `go test -json` stdout; fall back when it is not installed.
                    runner = vim.fn.executable("gotestsum") == 1 and "gotestsum" or "go",
                }),
                require("neotest-java")({}),
            },
        })

        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("NeotestOutputClose", { clear = true }),
            pattern = "neotest-output",
            callback = function(ev)
                vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = ev.buf, desc = "Close test output" })
            end,
        })
    end,
}
