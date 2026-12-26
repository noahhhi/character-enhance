-- Run from the repository root: lua tests/native_fixes.lua
local function eq(actual, expected, what)
    assert(actual == expected, what .. ": " .. tostring(actual) .. " ~= " .. tostring(expected))
end

TrinketType = { TRINKET_KIDS_DRAWING = 1 }
CollectibleType = { COLLECTIBLE_MOMS_BOX = 2, COLLECTIBLE_GUPPYS_TAIL = 3, COLLECTIBLE_OCULAR_RIFT = 4 }
ActiveSlot = { SLOT_PRIMARY = 0 }
ModCallbacks = { MC_POST_GAME_STARTED = 1, MC_POST_PEFFECT_UPDATE = 2, MC_POST_FIRE_TEAR = 3, MC_POST_UPDATE = 4 }
SoundEffect = { SOUND_OCCULAR_RIFT_SHOOT = 5 }
local seed, adds, removes, frame, stops = 42, 0, 0, 100, 0
local ownsBox, ownsDrawing, hasRift, shooting = true, true, true, false
local player = {
    IsDead = function() return false end,
    HasTrinket = function() return ownsDrawing end,
    GetCollectibleNum = function() return ownsBox and 1 or 0 end,
    AddCollectible = function() adds = adds + 1 end,
    RemoveCollectible = function() removes = removes + 1 end,
    HasCollectible = function() return hasRift end,
    GetShootingInput = function() return {X = shooting and 1 or 0, Y = 0} end,
}
local game = {
    GetSeeds = function() return {GetStartSeed = function() return seed end} end,
    GetNumPlayers = function() return 1 end,
    GetFrameCount = function() return frame end,
}
Game = function() return game end
GetPtrHash = function(p) return p end
Isaac = {GetPlayer = function() return player end}
SFXManager = function()
    return {IsPlaying = function() return true end, Stop = function(_, sound)
        eq(sound, SoundEffect.SOUND_OCCULAR_RIFT_SHOOT, "sound")
        stops = stops + 1
    end}
end

local function context(settings, saved)
    return {
        Settings = settings,
        Mod = {AddCallback = function() end},
        GetSavedModuleData = function() return saved or {} end,
        IsEnabled = function(self, key) return self.Settings[key] ~= false end,
        Save = function() end,
    }
end

local Kids = dofile("scripts/kids_drawing_form.lua")
local c = context({kidsDrawingFormFix = true, kidsDrawingNativeFix = false})
local legacy = Kids.New(c)
legacy:OnGameStarted(false)
eq(adds, 1, "legacy add")
eq(removes, 1, "legacy cleanup")
legacy:OnPlayerEffectUpdate(player)
eq(adds, 1, "legacy idempotence")
local saved = legacy:GetSaveData()

-- A fixed native build continuing a legacy run may already have a native count.
-- Do not remove an unprovable contribution; preserve the old ownership ledger.
local native = context({kidsDrawingFormFix = true, kidsDrawingNativeFix = true}, saved)
local resumed = Kids.New(native)
resumed:OnGameStarted(true)
eq(adds, 1, "native continue no add")
eq(removes, 1, "native continue no reverse")
eq(resumed:GetSaveData().applied["0"], 1, "preserved ledger")
ownsBox = false
resumed:OnPlayerEffectUpdate(player)
eq(removes, 1, "native item loss no reverse")
native.Settings.kidsDrawingNativeFix = false
resumed:OnSettingChanged(false, "kidsDrawingNativeFix")
eq(removes, 1, "native off deferred")
local reload = Kids.New(context(native.Settings, resumed:GetSaveData()))
reload:OnGameStarted(true)
eq(removes, 1, "continued suspension no reverse")
eq(reload:GetSaveData().nativeSuspended, true, "suspension persists")
seed = 43
ownsBox = true
reload:OnGameStarted(false)
eq(adds, 2, "fresh legacy resumes")
eq(removes, 2, "fresh legacy cleanup")
native.Settings.kidsDrawingNativeFix = true
reload:OnSettingChanged(true, "kidsDrawingNativeFix")
eq(reload:GetSaveData().nativeSuspended, true, "midrun suspension")
eq(adds, 2, "midrun no add")
eq(removes, 2, "midrun no reverse")
seed = 44
reload:OnGameStarted(false)
eq(adds, 2, "fresh native no add")
eq(removes, 2, "fresh native no reverse")
print("Kid's Drawing native compatibility tests passed")

local Ocular = dofile("scripts/ocular_rift_sound.lua")
local soundCtx = context({ocularRiftSoundFix = true, ocularRiftNativeFix = false})
local sound = Ocular.New(soundCtx)
sound:OnGameStarted()
sound:OnPostUpdate()
eq(stops, 1, "legacy idle sound filtered")
soundCtx.Settings.ocularRiftNativeFix = true
sound:OnPostUpdate()
eq(stops, 1, "native mode never stops sound")
soundCtx.Settings.ocularRiftNativeFix = false
shooting = true
sound:OnPostUpdate()
eq(stops, 1, "legitimate sound untouched")
shooting = false
frame = 110
sound:OnPostUpdate()
eq(stops, 2, "legacy resumes")
soundCtx.Settings.ocularRiftSoundFix = false
sound:OnPostUpdate()
eq(stops, 2, "disabled module")
print("Ocular Rift native compatibility tests passed")
