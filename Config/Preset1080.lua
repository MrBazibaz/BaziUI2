-- The 1080p layout inherits the 1440p template. Only resolution-specific
-- geometry differs; the first-install flow applies native UI scale separately.
BaziUI.Database.bundledPresetOverrides = BaziUI.Database.bundledPresetOverrides or {}
BaziUI.Database.bundledPresetOverrides["1920 x 1080"] = {
    chat = {
        defaultLayout = { width = 530 },
        inputWidth = 550,
        inputX = 2,
    },
    damageMeter = { width = 330, x = 886 },
    questTracker = {
        position = { [3] = -0.512939453125, [4] = 157 },
        width = 330,
    },
    firstUseGuides = true,
}
