local function native_typescript_bin(root)
    local candidates = {
        { package = "typescript7", bin = "bin/tsc" },
        { package = "@typescript/native-preview", bin = "bin/tsgo.js" },
        { package = "typescript", bin = "bin/tsc" },
    }
    for _, candidate in ipairs(candidates) do
        local package_dir = vim.fs.joinpath(root, "node_modules", candidate.package)
        local manifest = io.open(vim.fs.joinpath(package_dir, "package.json"))
        if manifest then
            local ok, package_json = pcall(vim.json.decode, manifest:read("*a"))
            manifest:close()
            local major = ok and tonumber(tostring(package_json.version):match("^(%d+)"))
            local bin = vim.fs.joinpath(package_dir, candidate.bin)
            if major and major >= 7 and vim.fn.executable(bin) == 1 then
                return bin
            end
        end
    end
end

local ts_ls_default_root_dir = vim.lsp.config.ts_ls.root_dir

local function typescript_project_root(bufnr)
    local markers = { { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock" }, { ".git" } }
    return vim.fs.root(bufnr, markers) or vim.fn.getcwd()
end

local typescript_servers = {
    tsc = {
        cmd = function(dispatchers, config)
            local bin = native_typescript_bin(config.root_dir)
            return vim.lsp.rpc.start({ bin, "--lsp", "--stdio" }, dispatchers)
        end,
        root_dir = function(bufnr, on_dir)
            local root = typescript_project_root(bufnr)
            if native_typescript_bin(root) then
                on_dir(root)
            end
        end,
    },
    ts_ls = {
        root_dir = function(bufnr, on_dir)
            ts_ls_default_root_dir(bufnr, function(root)
                if not native_typescript_bin(root) then
                    on_dir(root)
                end
            end)
        end,
    },
}

return typescript_servers
