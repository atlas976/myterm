-- Send Meta-C to the shell so the fzf directory picker works on macOS.
rex.bind("alt+c", function()
    local result, err = rex.block.call("com.superlogical.terminal", "write", { data = "\27c" })
    if not result then
        error(err)
    end
    return true
end)

-- Forward Command shortcuts as function keys for Neovim.
for key, sequence in pairs({
    h = "\27[1;2P",
    j = "\27[1;2Q",
    k = "\27[1;2R",
    l = "\27[1;2S",
    y = "\27[15;2~",
}) do
    rex.bind("cmd+" .. key, function()
        local result, err = rex.block.call("com.superlogical.terminal", "write", { data = sequence })
        if not result then
            error(err)
        end
        return true
    end)
end

-- Rex stores appearance in each client. Apply it from the command palette.
rex.action {
    name = "myterm_appearance",
    title = "Apply myterm Appearance",
    run = function()
        local config_home = os.getenv("XDG_CONFIG_HOME")
        if not config_home or config_home == "" then
            config_home = os.getenv("HOME") .. "/.config"
        end

        rex.client.queue("client.appearance.switch_mode", { mode = "dark" })
        rex.client.queue("client.theme.import", { path = config_home .. "/rex/themes/Gruvbox Dark" })
        rex.client.queue("client.setting.terminal.typography.font", { value = "MesloLGS NF" })
        rex.client.queue("client.setting.terminal.typography.size", { value = 20 })
        rex.client.queue("client.setting.terminal.cursor.style", { value = "block" })
    end,
}
