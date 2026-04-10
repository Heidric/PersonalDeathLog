local ADDON_NAME = "PersonalDeathLog"

local PDL = {}
_G[ADDON_NAME] = PDL

PDL.defaults = {
    version = 1,
    recordSeconds = 5,
    maxDeaths = 20,
    popup = {
        scale = 1.0,
        width = 460,
        height = 260,
        fontSize = 12,
        bgAlpha = 0.90,
        showTimestamps = 1,
        autoShow = 1,
    },
    minimap = {
        angle = 220,
    },
    deaths = {},
}

PDL.buffer = {}
PDL.pendingDeath = nil
PDL.deathFinalizeDelay = 0.50
PDL.combatEvents = {
    CHAT_MSG_COMBAT_CREATURE_VS_SELF_HITS = true,
    CHAT_MSG_COMBAT_CREATURE_VS_SELF_MISSES = true,
    CHAT_MSG_COMBAT_FRIENDLYPLAYER_HITS = true,
    CHAT_MSG_COMBAT_FRIENDLYPLAYER_MISSES = true,
    CHAT_MSG_COMBAT_PARTY_HITS = true,
    CHAT_MSG_COMBAT_PARTY_MISSES = true,
    CHAT_MSG_COMBAT_SELF_HITS = true,
    CHAT_MSG_COMBAT_SELF_MISSES = true,
    CHAT_MSG_SPELL_AURA_GONE_SELF = true,
    CHAT_MSG_SPELL_CREATURE_VS_PARTY_DAMAGE = true,
    CHAT_MSG_SPELL_CREATURE_VS_SELF_BUFF = true,
    CHAT_MSG_SPELL_CREATURE_VS_SELF_DAMAGE = true,
    CHAT_MSG_SPELL_DAMAGESHIELDS_ON_OTHERS = true,
    CHAT_MSG_SPELL_DAMAGESHIELDS_ON_SELF = true,
    CHAT_MSG_SPELL_FAILED_LOCALPLAYER = true,
    CHAT_MSG_SPELL_FRIENDLYPLAYER_BUFF = true,
    CHAT_MSG_SPELL_FRIENDLYPLAYER_DAMAGE = true,
    CHAT_MSG_SPELL_HOSTILEPLAYER_BUFF = true,
    CHAT_MSG_SPELL_HOSTILEPLAYER_DAMAGE = true,
    CHAT_MSG_SPELL_PARTY_BUFF = true,
    CHAT_MSG_SPELL_PARTY_DAMAGE = true,
    CHAT_MSG_SPELL_PERIODIC_CREATURE_DAMAGE = true,
    CHAT_MSG_SPELL_PERIODIC_FRIENDLYPLAYER_BUFFS = true,
    CHAT_MSG_SPELL_PERIODIC_FRIENDLYPLAYER_DAMAGE = true,
    CHAT_MSG_SPELL_PERIODIC_HOSTILEPLAYER_BUFFS = true,
    CHAT_MSG_SPELL_PERIODIC_HOSTILEPLAYER_DAMAGE = true,
    CHAT_MSG_SPELL_PERIODIC_PARTY_BUFFS = true,
    CHAT_MSG_SPELL_PERIODIC_PARTY_DAMAGE = true,
    CHAT_MSG_SPELL_PERIODIC_SELF_BUFFS = true,
    CHAT_MSG_SPELL_PERIODIC_SELF_DAMAGE = true,
    CHAT_MSG_SPELL_SELF_BUFF = true,
    CHAT_MSG_SPELL_SELF_DAMAGE = true,
}

PDL.selfEvents = {
    CHAT_MSG_COMBAT_CREATURE_VS_SELF_HITS = true,
    CHAT_MSG_COMBAT_CREATURE_VS_SELF_MISSES = true,
    CHAT_MSG_COMBAT_SELF_HITS = true,
    CHAT_MSG_COMBAT_SELF_MISSES = true,
    CHAT_MSG_SPELL_AURA_GONE_SELF = true,
    CHAT_MSG_SPELL_CREATURE_VS_SELF_BUFF = true,
    CHAT_MSG_SPELL_CREATURE_VS_SELF_DAMAGE = true,
    CHAT_MSG_SPELL_DAMAGESHIELDS_ON_SELF = true,
    CHAT_MSG_SPELL_FAILED_LOCALPLAYER = true,
    CHAT_MSG_SPELL_PERIODIC_SELF_BUFFS = true,
    CHAT_MSG_SPELL_PERIODIC_SELF_DAMAGE = true,
    CHAT_MSG_SPELL_SELF_BUFF = true,
    CHAT_MSG_SPELL_SELF_DAMAGE = true,
}

local eventFrame = CreateFrame("Frame", "PDLEventFrame")
PDL.eventFrame = eventFrame

local function CopyDefaults(target, defaults)
    local key, value

    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then
                target[key] = {}
            end

            CopyDefaults(target[key], value)
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

local function Clamp(value, minValue, maxValue)
    if value < minValue then
        return minValue
    end

    if value > maxValue then
        return maxValue
    end

    return value
end

function PDL:InitializeDatabase()
    if type(PersonalDeathLogDB) ~= "table" then
        PersonalDeathLogDB = {}
    end

    CopyDefaults(PersonalDeathLogDB, self.defaults)

    if type(PersonalDeathLogDB.deaths) ~= "table" then
        PersonalDeathLogDB.deaths = {}
    end

    self.db = PersonalDeathLogDB
    self:SanitizeDatabase()
end

function PDL:SanitizeDatabase()
    self.db.recordSeconds = Clamp(tonumber(self.db.recordSeconds) or self.defaults.recordSeconds, 1, 30)
    self.db.maxDeaths = Clamp(tonumber(self.db.maxDeaths) or self.defaults.maxDeaths, 1, 100)

    self.db.popup.scale = Clamp(tonumber(self.db.popup.scale) or self.defaults.popup.scale, 0.70, 1.50)
    self.db.popup.width = Clamp(tonumber(self.db.popup.width) or self.defaults.popup.width, 320, 760)
    self.db.popup.height = Clamp(tonumber(self.db.popup.height) or self.defaults.popup.height, 180, 520)
    self.db.popup.fontSize = Clamp(tonumber(self.db.popup.fontSize) or self.defaults.popup.fontSize, 8, 18)
    self.db.popup.bgAlpha = Clamp(tonumber(self.db.popup.bgAlpha) or self.defaults.popup.bgAlpha, 0.10, 1.00)

    if self.db.popup.showTimestamps ~= 0 then
        self.db.popup.showTimestamps = 1
    end

    if self.db.popup.autoShow ~= 0 then
        self.db.popup.autoShow = 1
    end

    self.db.minimap.angle = tonumber(self.db.minimap.angle) or self.defaults.minimap.angle

    self:TrimSavedDeaths()
end

function PDL:GetRecordSeconds()
    return self.db and self.db.recordSeconds or self.defaults.recordSeconds
end

function PDL:GetMaxDeaths()
    return self.db and self.db.maxDeaths or self.defaults.maxDeaths
end

function PDL:GetDisplayZone()
    local zone = GetRealZoneText()

    if not zone or zone == "" then
        zone = GetZoneText()
    end

    if not zone or zone == "" then
        zone = "Unknown Zone"
    end

    return zone
end

function PDL:BuildDeathTitle(entry)
    local timestamp = entry and entry.deathTimestamp or time()
    local zone = entry and entry.zone or self:GetDisplayZone()

    return string.format("%s - %s", zone, date("%Y-%m-%d %H:%M:%S", timestamp))
end

function PDL:TrimSavedDeaths()
    local deaths = self.db.deaths
    local maxDeaths = self:GetMaxDeaths()

    while table.getn(deaths) > maxDeaths do
        table.remove(deaths)
    end
end

function PDL:PruneBuffer(now)
    local retention = math.max(self:GetRecordSeconds(), 30)
    local cutoff = now - retention - 2

    while table.getn(self.buffer) > 0 and self.buffer[1].time < cutoff do
        table.remove(self.buffer, 1)
    end
end

function PDL:IsRelevantCombatLine(eventName, text)
    if not text or text == "" then
        return false
    end

    if self.selfEvents[eventName] then
        return true
    end

    if self.playerName and string.find(text, self.playerName, 1, true) then
        return true
    end

    if self.selfToken and self.selfToken ~= "" and string.find(text, self.selfToken, 1, true) then
        return true
    end

    return false
end

function PDL:CaptureCombatLine(eventName, text)
    local now

    if not self:IsRelevantCombatLine(eventName, text) then
        return
    end

    now = GetTime()

    table.insert(self.buffer, {
        time = now,
        event = eventName,
        text = text,
    })

    self:PruneBuffer(now)
end

function PDL:CreateDeathEntry(deathTime, deathTimestamp, zone, captureUntil)
    local effectiveDeathTime = deathTime or GetTime()
    local captureUpperBound = captureUntil or effectiveDeathTime
    local cutoff = effectiveDeathTime - self:GetRecordSeconds()
    local lines = {}
    local index
    local entry
    local saved
    local offset

    for index = 1, table.getn(self.buffer) do
        entry = self.buffer[index]

        if entry.time >= cutoff and entry.time <= captureUpperBound then
            offset = effectiveDeathTime - entry.time

            if offset < 0 then
                offset = 0
            end

            table.insert(lines, {
                offset = offset,
                event = entry.event,
                text = entry.text,
            })
        end
    end

    saved = {
        zone = zone or self:GetDisplayZone(),
        deathTimestamp = deathTimestamp or time(),
        lines = lines,
    }
    saved.title = self:BuildDeathTitle(saved)

    return saved
end

function PDL:BeginPendingDeath()
    self.pendingDeath = {
        deathTime = GetTime(),
        deathTimestamp = time(),
        zone = self:GetDisplayZone(),
        finalizeAt = GetTime() + self.deathFinalizeDelay,
    }
end

function PDL:FinalizePendingDeath()
    local pending = self.pendingDeath
    local entry

    if not pending then
        return
    end

    entry = self:CreateDeathEntry(pending.deathTime, pending.deathTimestamp, pending.zone, pending.finalizeAt)
    self.pendingDeath = nil

    self.lastDeath = entry
    self:StoreDeath(entry)

    if self.db.popup.autoShow == 1 and self.ShowDeathPopup then
        self:ShowDeathPopup(entry)
    end
end

function PDL:StoreDeath(entry)
    if not entry then
        return
    end

    table.insert(self.db.deaths, 1, entry)
    self:TrimSavedDeaths()
    self.selectedDeathIndex = 1
    self.listPage = 1

    if self.RefreshDeathList then
        self:RefreshDeathList()
    end

    if self.RefreshSelectedDeath then
        self:RefreshSelectedDeath()
    end
end

function PDL:HandlePlayerDeath()
    self:BeginPendingDeath()
end

function PDL:FormatLogLine(line)
    local prefix = ""

    if self.db.popup.showTimestamps == 1 and line.offset ~= nil then
        prefix = string.format("[-%.1fs] ", line.offset)
    end

    return prefix .. (line.text or "")
end

function PDL:ApplyConfiguration()
    self:SanitizeDatabase()

    if self.ApplyPopupStyle then
        self:ApplyPopupStyle()
    end

    if self.UpdateMinimapButtonPosition then
        self:UpdateMinimapButtonPosition()
    end

    if self.RefreshSettingsValues then
        self:RefreshSettingsValues()
    end

    if self.RefreshDeathList then
        self:RefreshDeathList()
    end

    if self.RefreshSelectedDeath then
        self:RefreshSelectedDeath()
    end
end

function PDL:OnSlashCommand(message)
    local text = message and string.gsub(message, "^%s+", "") or ""

    if text == "show" then
        if self.lastDeath and self.ShowDeathPopup then
            self:ShowDeathPopup(self.lastDeath)
            return
        end

        DEFAULT_CHAT_FRAME:AddMessage("|cffff8080Personal Death Log:|r No death log is available yet.")
        return
    end

    if self.ToggleSettings then
        self:ToggleSettings()
    end
end

function PDL:OnUpdate()
    if not self.pendingDeath then
        return
    end

    if GetTime() >= self.pendingDeath.finalizeAt then
        self:FinalizePendingDeath()
    end
end

function PDL:HandleEvent(eventName, arg)
    if eventName == "VARIABLES_LOADED" then
        self:InitializeDatabase()
        return
    end

    if eventName == "PLAYER_LOGIN" then
        self.playerName = UnitName("player")
        self.selfToken = YOU

        if self.CreateUI then
            self:CreateUI()
            self:ApplyConfiguration()
        end

        return
    end

    if eventName == "PLAYER_DEAD" then
        self:HandlePlayerDeath()
        return
    end

    if self.combatEvents[eventName] then
        self:CaptureCombatLine(eventName, arg)
    end
end

eventFrame:SetScript("OnEvent", function()
    PDL:HandleEvent(event, arg1)
end)

eventFrame:SetScript("OnUpdate", function()
    PDL:OnUpdate()
end)

eventFrame:RegisterEvent("VARIABLES_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_DEAD")

do
    local eventName

    for eventName in pairs(PDL.combatEvents) do
        eventFrame:RegisterEvent(eventName)
    end
end

SLASH_PERSONALDEATHLOG1 = "/pdl"
SLASH_PERSONALDEATHLOG2 = "/personaldeathlog"
SlashCmdList["PERSONALDEATHLOG"] = function(message)
    PDL:OnSlashCommand(message)
end
