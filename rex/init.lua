-- Send Meta-C to the shell so the fzf directory picker works on macOS.
rex.bind("alt+c", function()
    local result, err = rex.block.call("com.superlogical.terminal", "write", { data = "\27c" })
    if not result then
        error(err)
    end
    return true
end)

rex.bind("cmd+alt+h", "client.tab.previous")
rex.bind("cmd+alt+l", "client.tab.next")
rex.bind("cmd+alt+shift+p", "client.palette.toggle")
rex.bind("cmd+shift+t", "client.tab.close")

rex.bind("ctrl+cmd+t", "pane.split.auto")
rex.bind("ctrl+cmd+shift+t", "pane.close")
rex.bind("ctrl+cmd+w", "pane.move_to_new_tab")

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
    rex.bind("ctrl+cmd+" .. key, "pane.focus." .. direction)
    rex.bind("ctrl+cmd+shift+" .. key, "pane.move." .. direction)
end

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
        rex.client.queue("client.setting.themes.light.palette", { value = "merino-light" })
        rex.client.queue("client.setting.terminal.typography.font", { value = "MesloLGS NF" })
        rex.client.queue("client.setting.terminal.typography.size", { value = 20 })
        rex.client.queue("client.setting.terminal.typography.style", { value = "Bold" })
        rex.client.queue("client.setting.terminal.cursor.style", { value = "block" })
        rex.client.queue("client.setting.terminal.cursor.shaders", { value = false })
        rex.client.queue("client.setting.terminal.colors.contrast", { value = true })
        rex.client.queue("client.setting.terminal.colors.palette", { value = false })
        rex.client.queue("client.setting.terminal.colors.display_p3", { value = false })
        rex.client.queue("client.setting.interface.tab_behavior.fill", { value = false })
        rex.client.queue("client.setting.interface.tabs.color", { value = "active_tabs" })
        rex.client.queue("client.setting.interface.tabs.shell_icon_theme", { value = "default" })
        rex.client.queue("client.setting.interface.tabs.count", { value = 3 })
        rex.client.queue("client.setting.interface.app_icon.selection", { value = "shell" })
    end,
}
