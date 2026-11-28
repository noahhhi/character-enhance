local MazeCursePillLabel = {}

local SETTING_KEY = "mazeCursePillLabel"
local LABELS = { en = "Maze Curse", zh = "混乱诅咒" }

function MazeCursePillLabel.New(context)
    local game = Game()
    local showLabel = false
    local labelFont
    local labelWidths = {}
    local foreground = KColor(1, 1, 1, 1)
    local shadow = KColor(0, 0, 0, 0.9)

    context.Mod:AddCallback(ModCallbacks.MC_POST_UPDATE, function()
        showLabel = false
        if not context:IsEnabled(SETTING_KEY) or game:GetNumPlayers() == 0 then
            return
        end

        local player = Isaac.GetPlayer(0)
        local pill = player:GetPill(0)
        local color = pill & ~PillColor.PILL_GIANT_FLAG
        if color == PillColor.PILL_NULL or color == PillColor.PILL_GOLD
            or player:IsDead() or player:IsCoopGhost()
        then
            return
        end

        local itemPool = game:GetItemPool()
        showLabel = itemPool:IsPillIdentified(pill)
            and itemPool:GetPillEffect(pill, player) == PillEffect.PILLEFFECT_QUESTIONMARK
    end)

    context.Mod:AddCallback(ModCallbacks.MC_POST_RENDER, function()
        if not showLabel or not context:IsEnabled(SETTING_KEY) or game:IsPaused()
            or (MCM and MCM.IsVisible) or (ModConfigMenu and ModConfigMenu.IsVisible)
            or not game:GetHUD():IsVisible()
        then
            return
        end

        if not labelFont then
            labelFont = Font()
            labelFont:Load("font/cjk/lanapixel.fnt")
        end

        local label = LABELS[context.Settings.menuLanguage] or LABELS.en
        local width = labelWidths[label]
        if not width then
            width = labelFont:GetStringWidthUTF8(label)
            labelWidths[label] = width
        end

        -- Right-align above the primary pocket item's name and follow HUD inset.
        local offset = Options.HUDOffset
        local x = math.floor(Isaac.GetScreenWidth() - 23 - 22 * offset - width)
        local y = math.floor(Isaac.GetScreenHeight() - 21 - 16 * offset)
        labelFont:DrawStringUTF8(label, x + 1, y + 1, shadow, 0, false)
        labelFont:DrawStringUTF8(label, x, y, foreground, 0, false)
    end)
end

return MazeCursePillLabel
