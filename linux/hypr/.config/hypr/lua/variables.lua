-- Hyprland Variables Module

local M = {}

M.home = assert(os.getenv("HOME"), "HOME is not set")
M.mainMod = "SUPER"
M.scriptsDir = M.home .. "/.config/hypr/scripts"
M.terminal = "kitty"
M.fileManager = "nautilus --new-window"

return M
