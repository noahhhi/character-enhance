local MazeCursePillLabel = {}

local SETTING_KEY = "mazeCursePillLabel"
local LABELS = { en = "Maze Curse", zh = "混乱诅咒" }
local MASK_PATH = "gfx/character-enhance/ce_pill_name_mask.anm2"
local MASK_SIZE = 8
local MASK_HEIGHT = 15
local MIN_MASK_WIDTH = 28

function MazeCursePillLabel.New(context)
    local game = Game()
    local showLabel = false
    local labelFont
    local labelWidths = {}
    local nameMask = Sprite()
    nameMask:Load(MASK_PATH, true)
    local maskLoaded = nameMask:IsLoaded()
    if maskLoaded then
        nameMask:SetFrame("Idle", 0)
    end
    local maskPosition = Vector(0, 0)
    local maskScale = Vector(1, MASK_HEIGHT / MASK_SIZE)
    local previousMaskWidth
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
        if not maskLoaded or not showLabel or not context:IsEnabled(SETTING_KEY) or game:IsPaused()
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

        -- The stock Lua API cannot change the pocket name. Cover its text
        -- bounds at the primary pocket anchor, leaving the pill icon visible.
        local offset = Options.HUDOffset
        local right = math.floor(Isaac.GetScreenWidth() - 23 - 22 * offset)
        local y = math.floor(Isaac.GetScreenHeight() - 8 - 16 * offset)
        local maskWidth = math.max(MIN_MASK_WIDTH, width + 4)
        maskPosition.X = right + 2 - maskWidth
        maskPosition.Y = y - 2
        if maskWidth ~= previousMaskWidth then
            maskScale.X = maskWidth / MASK_SIZE
            nameMask.Scale = maskScale
            previousMaskWidth = maskWidth
        end

        nameMask:Render(maskPosition)
        local x = right - width
        labelFont:DrawStringUTF8(label, x + 1, y + 1, shadow, 0, false)
        labelFont:DrawStringUTF8(label, x, y, foreground, 0, false)
    end)
end

return MazeCursePillLabel
