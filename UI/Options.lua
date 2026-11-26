local ADDON, ns = ...
local L = ns.L

-- Entry in the game's own options (Esc > Options > AddOns > Epitaph) that
-- opens the Epitaph window, where every setting lives.
ns:On("PLAYER_LOGIN", function()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    pcall(function()
        local panel = CreateFrame("Frame")
        panel.name = "Epitaph"

        local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, -16)
        title:SetText("Epitaph")

        local desc = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
        desc:SetText(L.OPTIONS_DESC)

        local btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        btn:SetSize(180, 26)
        btn:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -16)
        btn:SetText(L.OPEN_WINDOW)
        btn:SetScript("OnClick", function()
            if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
            ns:ShowPage("settings")
        end)

        local category = Settings.RegisterCanvasLayoutCategory(panel, "Epitaph")
        Settings.RegisterAddOnCategory(category)
    end)
end)
