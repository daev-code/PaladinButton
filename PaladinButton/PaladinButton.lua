-- Paladin Button. Every press tries one spell; the next press tries the next one, so a spell on
-- cooldown costs one press and never holds up the others. The game doesn't let addons choose by
-- mana, health or buffs in combat, so the player chooses the seal.

local ADDON = ...
if select(2, UnitClass("player")) ~= "PALADIN" then return end

local options
local function say(text) DEFAULT_CHAT_FRAME:AddMessage("|cff9aa7b5Paladin Button:|r " .. text) end

local SEALS = { R = "Seal of Righteousness", W = "Seal of Wisdom", L = "Seal of Light", C = "Seal of the Crusader", J = "Seal of Justice", M = "Seal of Command" }
local ACTIONS = {
	{ "CLICK PaladinButtonMain:LeftButton", "Attack", "Keep pressing it." },
	{ "CLICK PaladinButtonConsecrate:LeftButton", "Consecration on / off", "Whether the attack key also casts Consecration. You can also click its icon." },
	{ "CLICK PaladinButtonRole:LeftButton", "Holy Shield on / off", "Whether the attack key also casts Holy Shield. Off is for off-tanking. You can also click its icon." },
}
BINDING_HEADER_PALADINBUTTON = "Paladin Button"
for _, action in ipairs(ACTIONS) do _G["BINDING_NAME_" .. action[1]] = action[2] end

--------------------------------------------------------------------------------
-- The secure buttons
--------------------------------------------------------------------------------

local function secureButton(name)
	local b = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
	b:RegisterForClicks("AnyDown")
	b:SetAttribute("useOnKeyDown", true)
	b:SetAttribute("type", "macro")
	b:SetAttribute("macrotext", "")
	return b
end
local main, seal = secureButton("PaladinButtonMain"), secureButton("PaladinButtonSeal")
local consecrate, role = secureButton("PaladinButtonConsecrate"), secureButton("PaladinButtonRole")

-- Which spell each press tries. J: seal and Judgement, H: Holy Strike, S: Holy Shield, C: Consecration.
-- With the other seals J is the seal and three Holy Strikes, so it holds H already.
main:SetAttribute("mode", "R")
main:SetAttribute("variant", 1)
-- "lead": this many presses try only the seal, so it comes first in a fight and after a switch.
local LEAD = 8
main:SetAttribute("lead", LEAD)
for mode in pairs(SEALS) do
	main:SetAttribute("order-" .. mode, mode == "R" and "JHSH" or "JS")
	main:SetAttribute("with-" .. mode, mode == "R" and "CJCHCS" or "CJCS")
end
main:SetAttribute("head", "/targetenemy [noharm][dead]\n/startattack [harm,nodead]\n")

-- "variant" is a number in the sequence's reset part. The game remembers the place in a sequence by
-- its text, so another number starts at the seal again. Restricted code may not contain braces.
SecureHandlerWrapScript(main, "OnClick", main, [[
	if button == "RightButton" or self:GetAttribute("setup") then return false end
	local mode = self:GetAttribute("mode")
	local list = self:GetAttribute((self:GetAttribute("consecrate") and "with-" or "order-") .. mode)
	if self:GetAttribute("offtank") then list = gsub(list, "S", "") end
	local step = (self:GetAttribute("step") or 0) + 1
	if step > strlen(list) then step = 1 end
	local slot = strsub(list, step, step)
	local lead = self:GetAttribute("lead") or 0
	if lead > 0 then
		slot, step = "J", 1
		self:SetAttribute("lead", lead - 1)
	end
	local macro
	if slot == "J" then
		macro = gsub(self:GetAttribute("seal-" .. mode), "#", tostring(9000 + self:GetAttribute("variant")))
		self:SetAttribute("used", true)
	else
		macro = self:GetAttribute("cast-" .. slot)
	end
	self:SetAttribute("step", step)
	self:SetAttribute("macrotext", self:GetAttribute("head") .. macro)
]])

-- Your own keys for the seals and Judgement click this button (see findKeys), with the seal's letter or
-- "Judge" as the mouse button. It casts what the key always cast and tells the attack key about it.
-- A seal's first press is the start of the new sequence, so the attack key goes on after the seal. Until
-- the attack key is used, more presses are plain casts; the game moves the sequence on for those too.
SecureHandlerWrapScript(seal, "OnClick", main, [[
	local mode = button
	if button == "Judge" then
		mode = owner:GetAttribute("mode")
		self:SetAttribute("macrotext", "/cast Judgement")
		if mode == "R" then return end
	end
	local line = owner:GetAttribute("seal-" .. mode)
	if not line then return false end
	local fresh = owner:GetAttribute("used") or owner:GetAttribute("mode") ~= mode
	if fresh then
		owner:SetAttribute("variant", owner:GetAttribute("variant") + 1)
		owner:SetAttribute("used", nil)
	end
	owner:SetAttribute("mode", mode)
	owner:SetAttribute("step", 0)
	owner:SetAttribute("lead", 10)
	if button ~= "Judge" then
		self:SetAttribute("macrotext", fresh and gsub(line, "#", tostring(9000 + owner:GetAttribute("variant"))) or owner:GetAttribute("plain-" .. mode))
	end
]])
SecureHandlerWrapScript(consecrate, "OnClick", main, [[
	owner:SetAttribute("consecrate", not owner:GetAttribute("consecrate"))
]])
SecureHandlerWrapScript(role, "OnClick", main, [[
	owner:SetAttribute("offtank", not owner:GetAttribute("offtank"))
]])

-- The game moves a sequence on by spell ID, and a plain name can mean another rank than the one it
-- casts. So the rank is added where the game confirms it's the same spell.
local function ranked(name)
	local info = C_Spell.GetSpellInfo(name)
	local rank = info and C_Spell.GetSpellSubtext(info.spellID)
	if type(rank) ~= "string" or not rank:find("%d") then return name end
	local full = name .. "(" .. rank .. ")"
	return C_Spell.GetSpellIDForSpellIdentifier(full) == info.spellID and full or name
end

local function writeMacros()
	if InCombatLockdown() then return end
	local strike, judgement = ranked("Holy Strike"), ranked("Judgement")
	main:SetAttribute("cast-H", "/cast [harm,nodead] Holy Strike")
	main:SetAttribute("cast-S", "/cast Holy Shield")
	main:SetAttribute("cast-C", "/cast Consecration")
	main:SetAttribute("seal-R", "/castsequence reset=combat/# " .. ranked(SEALS.R) .. ", " .. judgement)
	-- Holy Strike's cooldown is the clock that puts the seal up again before it runs out.
	for mode, name in pairs(SEALS) do
		main:SetAttribute("plain-" .. mode, "/cast " .. name)
		if mode ~= "R" then
			main:SetAttribute("seal-" .. mode, "/castsequence reset=combat/# " .. table.concat({ ranked(name), strike, strike, strike }, ", "))
		end
	end
end

--------------------------------------------------------------------------------
-- Your own keys for the seals and Judgement
--------------------------------------------------------------------------------

-- first action slot and key command of each bar
local BARS = { { 1, "ACTIONBUTTON" }, { 61, "MULTIACTIONBAR1BUTTON" }, { 49, "MULTIACTIONBAR2BUTTON" }, { 25, "MULTIACTIONBAR3BUTTON" },
	{ 37, "MULTIACTIONBAR4BUTTON" }, { 145, "MULTIACTIONBAR5BUTTON" }, { 157, "MULTIACTIONBAR6BUTTON" }, { 169, "MULTIACTIONBAR7BUTTON" } }
local clickFor = { Judgement = "Judge" }
for mode, name in pairs(SEALS) do clickFor[name] = mode end

-- calls what(spell name, key command) for every spell on the bars
local function eachBarSpell(what)
	for _, bar in ipairs(BARS) do
		for i = 1, 12 do
			local kind, id = GetActionInfo(bar[1] + i - 1)
			local name = kind == "spell" and id and C_Spell.GetSpellName(id)
			if name then what(name, bar[2] .. i) end
		end
	end
end

local overrides = CreateFrame("Frame")
local foundKeys, applied, waiting = {}, nil, nil
local showKeys -- set by the settings window

-- The keys stay yours: they're only redirected while the addon is on.
local function findKeys()
	if InCombatLockdown() then return end -- again after the fight
	local keys, list = {}, {}
	local function add(name, command)
		local click = clickFor[name]
		if not click then return end
		for _, key in ipairs({ GetBindingKey(command) }) do
			if not keys[key] then
				keys[key] = click
				list[#list + 1] = { key, name }
			end
		end
	end
	eachBarSpell(add)
	for name in pairs(clickFor) do add(name, "SPELL " .. name) end
	table.sort(list, function(a, b) return a[2] .. a[1] < b[2] .. b[1] end)
	local now = ""
	for _, entry in ipairs(list) do now = now .. entry[1] .. "=" .. entry[2] .. ";" end
	if now == applied then return end -- setting them reports a change of keys as well
	applied, foundKeys = now, list
	ClearOverrideBindings(overrides)
	for key, click in pairs(keys) do SetOverrideBindingClick(overrides, true, key, "PaladinButtonSeal", click) end
	if showKeys then showKeys() end
end
local function findKeysSoon()
	if waiting then return end
	waiting = true
	C_Timer.After(.3, function()
		waiting = nil
		findKeys()
	end)
end

--------------------------------------------------------------------------------
-- What's on the screen: the chosen seal and how long it lasts, the button's spells with their
-- cooldowns, and small icons at the sides when another seal would help
--------------------------------------------------------------------------------

local SIZE, SMALL = 44, 21
local SEAL_TIME, IDLE_ALPHA = 30, .35
local COLORS = { R = { .86, .68, .34 }, W = { .38, .56, .84 }, L = { .80, .80, .62 }, C = { .78, .45, .32 }, J = { .62, .54, .76 }, M = { .80, .52, .30 } }
local MISSING, NEUTRAL = { .60, .27, .24 }, { .28, .28, .28 }
local SCALES = { small = .85, large = 1.25 }

main:SetSize(SIZE, SIZE)
main:SetPoint("CENTER", 0, -180)
main:SetMovable(true)
main:SetClampedToScreen(true)

-- Everything visible is on this frame. It isn't secure, so it can change in combat.
local view = CreateFrame("Frame", nil, main)
view:SetAllPoints()

local function rectangle(parent, layer, around, out, r, g, b, a)
	local t = parent:CreateTexture(nil, "BACKGROUND", nil, layer)
	t:SetPoint("TOPLEFT", around, "TOPLEFT", -out, out)
	t:SetPoint("BOTTOMRIGHT", around, "BOTTOMRIGHT", out, -out)
	t:SetColorTexture(r, g, b, a)
	return t
end
local function spellIcon(parent, size)
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetSize(size, size)
	t:SetTexCoord(.08, .92, .08, .92)
	return t
end
-- a white layer that lights up and fades
local function flashOn(parent, around)
	local t = parent:CreateTexture(nil, "OVERLAY")
	t:SetAllPoints(around)
	t:SetColorTexture(1, 1, 1, 1)
	t:SetBlendMode("ADD")
	t:SetAlpha(0)
	return t
end

local glow = view:CreateTexture(nil, "BACKGROUND", nil, -8)
glow:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\glow")
glow:SetBlendMode("ADD")
glow:SetPoint("CENTER")
glow:SetSize(SIZE * 1.9, SIZE * 1.9)
rectangle(view, -7, view, 2, 0, 0, 0, .85)
local edge = rectangle(view, -6, view, 1, 1, 1, 1, 1)
rectangle(view, -5, view, 0, .05, .05, .05, 1)
local current = spellIcon(view, SIZE)
current:SetPoint("CENTER")
local shine = view:CreateTexture(nil, "OVERLAY")
shine:SetPoint("TOPLEFT")
shine:SetPoint("BOTTOMRIGHT", view, "RIGHT")
shine:SetTexture("Interface\\Buttons\\WHITE8X8")
shine:SetGradient("VERTICAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, .13))
-- the global cooldown, taken from a seal because seals have no cooldown of their own
local sweep = CreateFrame("Cooldown", nil, view, "CooldownFrameTemplate")
sweep:SetAllPoints()
sweep:SetDrawEdge(true)
sweep:SetDrawBling(false)
sweep:SetSwipeColor(0, 0, 0, .55)
sweep:SetHideCountdownNumbers(true)
local over = CreateFrame("Frame", nil, view)
over:SetAllPoints()
over:SetFrameLevel(sweep:GetFrameLevel() + 2)
local mainFlash = flashOn(over, over)
local keyText = over:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
keyText:SetPoint("TOPRIGHT", -1, -2)
local roleText = over:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
roleText:SetPoint("BOTTOMLEFT", 2, 2)

-- The bright frame around what the next press tries. Each icon has its own, so it glides from one to the next.
local function markerOn(parent, around, out)
	local f = CreateFrame("Frame", nil, parent)
	f:SetPoint("TOPLEFT", around, "TOPLEFT", -out, out)
	f:SetPoint("BOTTOMRIGHT", around, "BOTTOMRIGHT", out, -out)
	f:SetFrameLevel(parent:GetFrameLevel() + 6)
	for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, 2 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 2 }, { "TOPLEFT", "BOTTOMLEFT", 2, 0 }, { "TOPRIGHT", "BOTTOMRIGHT", 2, 0 } }) do
		local line = f:CreateTexture(nil, "OVERLAY")
		line:SetPoint(side[1])
		line:SetPoint(side[2])
		if side[3] > 0 then line:SetWidth(side[3]) else line:SetHeight(side[4]) end
		line:SetColorTexture(1, .96, .84, 1)
	end
	f:SetAlpha(0)
	return f
end
local markers = {} -- by spell name, or "seal"

-- time left on the seal
local track = CreateFrame("Frame", nil, view)
track:SetSize(SIZE, 4)
track:SetPoint("TOP", view, "BOTTOM", 0, -5)
rectangle(track, -7, track, 1, 0, 0, 0, .85)
rectangle(track, -6, track, 0, .12, .12, .12, 1)
local fill = track:CreateTexture(nil, "ARTWORK")
fill:SetPoint("TOPLEFT")
fill:SetPoint("BOTTOMLEFT")
fill:SetTexture("Interface\\Buttons\\WHITE8X8")

-- the spells the button tries
local row = CreateFrame("Frame", nil, view)
row:SetSize(5 * SMALL + 4 * 4, SMALL)
row:SetPoint("TOP", track, "BOTTOM", 0, -6)
local cells, byName = {}, {}
for i, name in ipairs({ "seal", "Holy Strike", "Holy Shield", "Judgement", "Consecration" }) do
	local cell = CreateFrame("Frame", nil, row)
	cell:SetSize(SMALL, SMALL)
	cell:SetPoint("LEFT", (i - 1) * (SMALL + 4), 0)
	cell.back = rectangle(cell, -7, cell, 1, 0, 0, 0, .85)
	cell.name = name
	cell.icon = spellIcon(cell, SMALL)
	cell.icon:SetPoint("CENTER")
	cell.cooldown = CreateFrame("Cooldown", nil, cell, "CooldownFrameTemplate")
	cell.cooldown:SetAllPoints()
	cell.cooldown:SetDrawEdge(false)
	cell.cooldown:SetDrawBling(false)
	cell.cooldown:SetSwipeColor(0, 0, 0, .72)
	cell.cooldown:SetHideCountdownNumbers(false)
	cell.cooldown:SetMinimumCountdownDuration(2000)
	cell.cooldown:SetCountdownFont("NumberFontNormalSmall")
	local top = CreateFrame("Frame", nil, cell)
	top:SetAllPoints()
	top:SetFrameLevel(cell.cooldown:GetFrameLevel() + 2)
	cell.flash = flashOn(top, top)
	cell.off = cell:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	cell.off:SetPoint("TOP", cell, "BOTTOM", 0, -3)
	cell.off:SetTextColor(.80, .38, .33)
	markers[name] = markerOn(cell, cell, 2)
	cells[i], byName[name] = cell, cell
end

-- The click areas on the Holy Shield and Consecration icons. They're secure, so they're placed from the main button: anything they
-- were anchored to would be locked in combat too.
local AREAS = { [role] = 2, [consecrate] = 4 } -- icons to the left of it
for area, before in pairs(AREAS) do
	area:SetSize(SMALL, SMALL)
	area:SetPoint("TOPLEFT", main, "BOTTOM", before * (SMALL + 4) - (5 * SMALL + 4 * 4) / 2, -15)
end

-- The two hints breathe slowly. The game sets their visibility, "holder" only does the breathing.
local holder = CreateFrame("Frame", nil, view)
holder:SetAllPoints()
local function hint(point, relative, x)
	local icon = spellIcon(holder, SMALL)
	icon:SetPoint(point, view, relative, x, 0)
	return { icon = icon, back = rectangle(holder, -7, icon, 1, 0, 0, 0, .85) }
end
local manaHint, healthHint = hint("RIGHT", "LEFT", -7), hint("LEFT", "RIGHT", 7)

-- Mana and health can be hidden from addons in combat. The game works out the visibility from these
-- curves itself, so the hints work without the addon ever knowing the numbers.
local function curve(...)
	local c = C_CurveUtil.CreateCurve()
	c:SetType(Enum.LuaCurveType.Step)
	for i = 1, select("#", ...), 2 do c:AddPoint((select(i, ...)), (select(i + 1, ...))) end
	return c
end
local lowMana, enoughMana = curve(0, 1, .25, 0), curve(0, 0, .4, 1)
local lowHealth, enoughHealth = curve(0, 1, .5, 0), curve(0, 0, .85, 1)

-- mode: { icon on the mana side, when, icon on the health side, when }
local HINTS = { R = { "W", lowMana, "L", lowHealth }, W = { "R", enoughMana, "L", lowHealth }, L = { "W", lowMana, "R", enoughHealth } }
for mode in pairs(SEALS) do HINTS[mode] = HINTS[mode] or HINTS.R end
local MANA = Enum.PowerType.Mana

local function setHint(h, alpha)
	h.icon:SetAlpha(alpha)
	h.back:SetAlpha(alpha)
end
local function updateHints()
	local h = HINTS[main:GetAttribute("mode")]
	if options.noHints or UnitIsDeadOrGhost("player") then
		setHint(manaHint, 0)
		setHint(healthHint, 0)
		return
	end
	setHint(manaHint, UnitPowerPercent("player", MANA, false, h[2]))
	setHint(healthHint, UnitHealthPercent("player", true, h[4]))
end

-- The seal that's up: { name, ends }. false: none. nil: the game didn't tell.
local active = false
local sealTime = SEAL_TIME
local modeOf = {}
for mode, name in pairs(SEALS) do modeOf[name] = mode end
local function secret(value) return issecretvalue and issecretvalue(value) end

-- Outside combat the buff itself can be read, which also gives its real length.
local function readSeal()
	if InCombatLockdown() then return end
	active = false
	for _, name in pairs(SEALS) do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL")
		if ok and not secret(aura) and type(aura) == "table" then
			local ends, length = aura.expirationTime, aura.duration
			if secret(ends) or secret(length) or type(ends) ~= "number" or type(length) ~= "number" then active = nil return end
			if length > 0 then sealTime = length end
			active = { name = name, ends = length > 0 and ends or math.huge }
			return
		end
	end
end

local flashes = {} -- texture: strength left
local function noteCast(spellID)
	local name = not secret(spellID) and C_Spell.GetSpellName(spellID)
	if secret(name) or not name then
		if InCombatLockdown() then active = nil end
		return
	end
	if name:find("^Seal of ") then
		active = { name = name, ends = GetTime() + sealTime }
		flashes[mainFlash] = .55
		flashes[byName.seal.flash] = .8
		-- a seal clicked on the bar counts too, outside combat
		if modeOf[name] and not InCombatLockdown() and main:GetAttribute("mode") ~= modeOf[name] then
			main:SetAttribute("variant", main:GetAttribute("variant") + 1)
			main:SetAttribute("mode", modeOf[name])
		end
	elseif name == "Judgement" then
		active = false
	end
	if byName[name] then flashes[byName[name].flash] = .8 end
end

-- TEMPORARY: writes down what was really cast, to compare the server with the simulated fights.
local note
local function log(spellID)
	options.log = options.log or {}
	local hiddenID = secret(spellID)
	local name = not hiddenID and C_Spell.GetSpellName(spellID)
	local entry = { t = math.floor(GetTime() * 10) / 10, id = hiddenID and "hidden" or spellID, name = not secret(name) and name or nil,
		fight = InCombatLockdown(), mode = main:GetAttribute("mode"), before = note() }
	local place = #options.log + 1
	if place > 300 then return end
	options.log[place] = entry
	C_Timer.After(.4, function()
		entry.after = note()
		local up = {}
		for _, sealName in pairs(SEALS) do
			local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", sealName, "HELPFUL")
			if not ok then up[#up + 1] = "error" break
			elseif secret(aura) then up[#up + 1] = "hidden" break
			elseif aura then up[#up + 1] = sealName end
		end
		entry.buff = table.concat(up, ",")
	end)
end

local function updateCooldowns()
	local gcd = C_Spell.GetSpellCooldownDuration(SEALS.R, false)
	if gcd then sweep:SetCooldownFromDurationObject(gcd) else sweep:Clear() end
	for i, cell in ipairs(cells) do
		local duration = i > 1 and C_Spell.GetSpellCooldownDuration(cell.name, true)
		if duration then cell.cooldown:SetCooldownFromDurationObject(duration) else cell.cooldown:Clear() end
	end
end

-- Switched off: grey, dark, with a dull red edge and OFF under it.
local function showSwitch(cell, on)
	cell.icon:SetDesaturated(not on)
	cell.icon:SetAlpha(on and 1 or .3)
	cell.off:SetText(on and "" or "OFF")
	if on then cell.back:SetColorTexture(0, 0, 0, .85) else cell.back:SetColorTexture(MISSING[1], MISSING[2], MISSING[3], 1) end
end
local function updateRow()
	local mode = main:GetAttribute("mode")
	row:SetShown(not options.noRow)
	local offtank = main:GetAttribute("offtank")
	showSwitch(byName["Holy Shield"], not offtank)
	roleText:SetText(offtank and "OT" or "")
	byName["Judgement"].icon:SetAlpha(mode == "R" and 1 or .3)
	local burning = main:GetAttribute("consecrate")
	showSwitch(byName["Consecration"], burning)
	if burning then byName["Consecration"].back:SetColorTexture(.85, .5, .2, 1) end
end

local function updateIcons()
	local mode = main:GetAttribute("mode")
	local h = HINTS[mode]
	current:SetTexture(C_Spell.GetSpellTexture(SEALS[mode]))
	manaHint.icon:SetTexture(C_Spell.GetSpellTexture(SEALS[h[1]]))
	healthHint.icon:SetTexture(C_Spell.GetSpellTexture(SEALS[h[3]]))
	byName.seal.name = SEALS[mode]
	for _, cell in ipairs(cells) do
		local texture = C_Spell.GetSpellTexture(cell.name)
		if texture then cell.icon:SetTexture(texture) end
		cell.icon:SetDesaturated(not texture)
	end
	local key = GetBindingKey(ACTIONS[1][1])
	keyText:SetText(key and GetBindingText(key, 1) or "")
	updateHints()
	updateRow()
end

-- Where the seal line is: "seal", "Judgement" or "Holy Strike".
local function inSequence()
	-- the game knows where its sequence is
	local sequence = main:GetAttribute("seal-" .. main:GetAttribute("mode"))
	if not sequence then return end
	sequence = sequence:gsub("^/castsequence ", ""):gsub("#", tostring(9000 + main:GetAttribute("variant")))
	local _, _, spell = QueryCastSequence(sequence)
	if secret(spell) or type(spell) ~= "string" then return end
	if spell:find("^seal of ") then return "seal" end
	return spell:find("^holy strike") and "Holy Strike" or spell:find("^judgement") and "Judgement" or nil
end

note = inSequence

-- What the next press tries: the same steps as the secure code above, only looking.
local SLOTS = { H = "Holy Strike", S = "Holy Shield", C = "Consecration" }
local function nextSpell()
	local mode = main:GetAttribute("mode")
	local slot = "J"
	if (main:GetAttribute("lead") or 0) == 0 then
		local list = main:GetAttribute((main:GetAttribute("consecrate") and "with-" or "order-") .. mode)
		if main:GetAttribute("offtank") then list = list:gsub("S", "") end
		local step = (main:GetAttribute("step") or 0) + 1
		if step > #list then step = 1 end
		slot = list:sub(step, step)
	end
	if slot ~= "J" then return SLOTS[slot] end
	return inSequence()
end

-- The whoosh of a holy spell that fails. The button tries spells that aren't ready on purpose, so it
-- would sound all the time. This mutes the file everywhere, also for other paladins and priests.
local FIZZLE = 569772 -- sound/spells/fizzle/fizzleholya
local function updateSound()
	if not MuteSoundFile then return end
	if options.fizzle then UnmuteSoundFile(FIZZLE) else MuteSoundFile(FIZZLE) end
end

-- "Spell is not ready yet", in red and spoken: off for a moment after each press, so it still comes
-- for spells pressed on the action bars. Other errors, like out of range, always come.
local NOT_READY = { LE_GAME_ERR_SPELL_COOLDOWN or false, LE_GAME_ERR_ABILITY_COOLDOWN or false }
local QUIET_TIME = .5
local quietUntil
local quieted = {}
local function hushErrors()
	if options.fizzle or not (UIErrorsFrame and UIErrorsFrame.SetMessageTypeEnabled) then return end
	quietUntil = GetTime() + QUIET_TIME
	for _, kind in ipairs(NOT_READY) do
		-- leave it alone if something else has switched it off already
		if kind and not quieted[kind] and not (BLACK_LISTED_MESSAGE_TYPES and BLACK_LISTED_MESSAGE_TYPES[kind]) then
			quieted[kind] = true
			UIErrorsFrame:SetMessageTypeEnabled(kind, false)
		end
	end
end
local function allowErrors()
	quietUntil = nil
	for kind in pairs(quieted) do
		UIErrorsFrame:SetMessageTypeEnabled(kind, true)
		quieted[kind] = nil
	end
end

-- Whether that press can cast something: not on cooldown, and with the mana (or seal) it needs.
local function isReady(name)
	local info = C_Spell.GetSpellCooldown(name)
	return not (info and info.isActive) and C_Spell.IsSpellUsable(name) ~= false
end

local WAITING = .35 -- the frame's strength while the spell isn't ready
local press, alpha = 0, 1
local function animate(_, elapsed)
	local now = GetTime()
	local fighting = InCombatLockdown()
	if quietUntil and now >= quietUntil then allowErrors() end
	if active and now >= active.ends then active = false end

	local color, left = NEUTRAL, 0
	if active then
		color = COLORS[modeOf[active.name] or ""] or { .6, .6, .6 }
		left = math.min(1, (active.ends - now) / sealTime)
	elseif active == nil then
		color = COLORS[main:GetAttribute("mode")]
	elseif fighting then
		color = MISSING
	end
	edge:SetColorTexture(color[1], color[2], color[3], 1)
	fill:SetVertexColor(color[1], color[2], color[3])
	fill:SetWidth(math.max(.01, SIZE * left))
	track:SetShown(active ~= nil)
	current:SetDesaturated(active == false and fighting)
	-- the glow beats during the seal's last seconds, and while it's missing in a fight
	local beat = .5 + .5 * math.sin(now * 7)
	local strength = active and (active.ends - now > 5 and .45 or .2 + .5 * beat) or active == false and fighting and .15 + .4 * beat or 0
	glow:SetVertexColor(color[1], color[2], color[3])
	glow:SetAlpha(strength)

	for texture, strong in pairs(flashes) do
		strong = strong - elapsed * 2
		texture:SetAlpha(math.max(0, strong))
		flashes[texture] = strong > 0 and strong or nil
	end
	local coming = nextSpell()
	byName.seal.icon:SetAlpha(inSequence() == "seal" and 1 or .3) -- bright while the seal is due
	local aim = coming and (isReady(coming == "seal" and SEALS[main:GetAttribute("mode")] or coming) and 1 or WAITING)
	for name, marker in pairs(markers) do
		local shown = marker.strength or 0
		local goal = name == coming and aim or 0
		shown = shown < goal and math.min(goal, shown + elapsed * 20) or math.max(goal, shown - elapsed * 7)
		if shown ~= marker.strength then
			marker.strength = shown
			marker:SetAlpha(shown)
		end
	end

	-- the icon gives way when pressed
	press = math.max(0, press - elapsed * 7)
	local size = SIZE - 5 * press
	current:SetSize(size, size)
	holder:SetAlpha(.7 + .3 * math.sin(now * 3))

	local wanted = options.hidden and 0
		or (options.noFade or fighting or UnitExists("target") or main:IsMouseOver() or main:GetAttribute("setup")) and 1 or IDLE_ALPHA
	if alpha ~= wanted then
		local step = elapsed * 4
		alpha = alpha < wanted and math.min(wanted, alpha + step) or math.max(wanted, alpha - step)
	end
	main:SetAlpha(alpha)
end

local function updateShown()
	if InCombatLockdown() then return end
	main:EnableMouse(not options.hidden)
	main:SetScale(SCALES[options.size] or 1)
	for area in pairs(AREAS) do
		area:SetScale(SCALES[options.size] or 1)
		area:SetFrameLevel(view:GetFrameLevel() + 10)
		area:EnableMouse(not options.hidden and not options.noRow)
	end
	updateRow()
end

--------------------------------------------------------------------------------
-- Settings and help
--------------------------------------------------------------------------------

local window, listening
local moveKeys
local rows = {}

local HELP = "Keep pressing the attack key. Each press tries one spell: seal or Judgement, Holy Strike, Holy Shield, and Consecration if it's on.\n\n"
	.. "Your own seal keys work as before, and the attack key then keeps that seal up. It only judges Righteousness by itself. Judge the others with your Judgement key; the attack key puts the seal up again. In a fight this needs the keys, not a click on the bar.\n\n"
	.. "The big icon is your seal, and the bar under it is the time left. A grey icon with a dull red edge means no seal is up: press its key again. OT means Holy Shield is off.\n\n"
	.. "The first small icon is the seal: bright when it's due, dark while it's up. The bright frame is what the next press tries. It's dim while that spell isn't ready. The dark sweep is the global cooldown.\n\n"
	.. "A small icon on the left suggests another seal because of your mana (Wisdom under 25%, back at 40%), one on the right because of your health (Light under 50%, back at 85%).\n\n"
	.. "Consecration breaks crowd control. Its icon is lit while it's on, and it stays on until you turn it off.\n\n"
	.. "While this window is open the button doesn't cast, and you can drag it."

local function tooltip(frame, text)
	local ticket = 0
	frame:HookScript("OnEnter", function(self)
		ticket = ticket + 1
		local mine = ticket
		if options.noTooltips then return end
		C_Timer.After(.6, function()
			if mine ~= ticket or not self:IsVisible() then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(text, .9, .9, .9, 1, true)
			GameTooltip:Show()
		end)
	end)
	frame:HookScript("OnLeave", function(self)
		ticket = ticket + 1
		if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
	end)
end

local function refresh()
	if not window then return end
	for i, action in ipairs(ACTIONS) do
		local key = GetBindingKey(action[1])
		rows[i]:SetText(listening == i and "Press a key..." or key and GetBindingText(key) or "Not set")
	end
end

-- The game says yes but changes nothing while a key still has another command, so that comes off first.
local function setKey(key, command)
	SetBinding(key, nil)
	SetBinding(key, command)
	return GetBindingAction(key) == command
end

local function listen(i)
	listening = i
	window:EnableKeyboard(i ~= nil)
	refresh()
end

local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true }
local function keyPressed(_, key)
	if not listening or MODIFIERS[key] then return end
	local action = ACTIONS[listening]
	if key == "ESCAPE" then return listen(nil) end
	if InCombatLockdown() then listen(nil) return say("Not possible in combat.") end
	key = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
	local before = GetBindingAction(key)
	for _, old in ipairs({ GetBindingKey(action[1]) }) do SetBinding(old, nil) end
	if setKey(key, action[1]) then
		say(GetBindingText(key) .. ": " .. action[2] .. "." .. (before ~= "" and before ~= action[1] and " It was used for: " .. (GetBindingName(before) or before) .. "." or ""))
	else
		setKey(key, before ~= "" and before or nil)
		say("The game didn't accept " .. GetBindingText(key) .. ".")
	end
	SaveBindings(GetCurrentBindingSet())
	listen(nil)
	updateIcons()
end

local function button(parent, width, text, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(width, 22)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return b
end

local function createWindow()
	window = CreateFrame("Frame", "PaladinButtonFrame", UIParent, "BackdropTemplate")
	window:Hide()
	window:SetSize(400, 600)
	window:SetPoint("CENTER", 0, 60)
	window:SetFrameStrata("DIALOG")
	window:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	window:SetBackdropColor(.06, .06, .06, .92)
	window:SetBackdropBorderColor(.25, .25, .25, 1)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	window:SetScript("OnKeyDown", keyPressed)
	window:EnableKeyboard(false)
	tinsert(UISpecialFrames, "PaladinButtonFrame")
	local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -12)
	title:SetText("Paladin Button")
	button(window, 60, "Close", function() window:Hide() end):SetPoint("TOPRIGHT", -8, -8)

	for i, action in ipairs(ACTIONS) do
		local label = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		label:SetPoint("TOPLEFT", 12, -46 - (i - 1) * 26)
		label:SetText(action[2])
		local b = button(window, 150, "", function(_, click)
			if InCombatLockdown() then return say("Not possible in combat.") end
			if click == "RightButton" then
				for _, old in ipairs({ GetBindingKey(action[1]) }) do SetBinding(old, nil) end
				SaveBindings(GetCurrentBindingSet())
				updateIcons()
				return listen(nil)
			end
			listen(i)
		end)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetPoint("TOPRIGHT", -12, -40 - (i - 1) * 26)
		tooltip(b, action[3] .. "\n\nClick, then press the key. Escape cancels, right-click removes the key.")
		rows[i] = b
	end

	local seals = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	seals:SetPoint("TOPLEFT", 12, -124)
	seals:SetWidth(376)
	seals:SetJustifyH("LEFT")
	showKeys = function()
		local parts = {}
		for _, entry in ipairs(foundKeys) do parts[#parts + 1] = GetBindingText(entry[1]) .. " " .. entry[2]:gsub("^Seal of t?h?e? ?", "") end
		seals:SetText(#parts > 0 and "Your keys: " .. table.concat(parts, ", ") or "No keys found for your seals. Put the seals on an action bar button that has a key.")
	end
	showKeys()

	local function option(x, y, name, on, off, tip, after)
		local b
		b = button(window, 122, "", function()
			if InCombatLockdown() then return say("Not possible in combat.") end
			options[name] = not options[name] or nil
			b:SetText(options[name] and off or on)
			after()
		end)
		b:SetText(options[name] and off or on)
		b:SetPoint("TOPLEFT", x, y)
		tooltip(b, tip)
	end
	option(12, -152, "hidden", "Hide button", "Show button", "Hides the button on the screen. The keys keep working.", updateShown)
	option(139, -152, "noHints", "Hide hints", "Show hints", "The small icons that suggest another seal because of your mana or health.", updateHints)
	option(266, -152, "noTooltips", "Hide tooltips", "Show tooltips", "Explanations like this one.", function() GameTooltip:Hide() end)

	option(12, -178, "noRow", "Hide cooldowns", "Show cooldowns", "The row with the button's spells and their cooldowns.", updateShown)
	option(139, -178, "noFade", "Don't fade", "Fade when idle", "Outside combat and without a target the button fades into the background.", function() end)
	option(12, -204, "fizzle", "Show cast errors", "Hide cast errors", "The \"not ready yet\" text after pressing the attack key, and the whoosh of a holy spell that fails. The whoosh is muted for everyone near you too.", updateSound)
	local size
	local NEXT, LABEL = { small = false, large = "small" }, { small = "Size: small", large = "Size: large" }
	size = button(window, 122, LABEL[options.size] or "Size: normal", function()
		if InCombatLockdown() then return say("Not possible in combat.") end
		if options.size then options.size = NEXT[options.size] or nil else options.size = "large" end
		size:SetText(LABEL[options.size] or "Size: normal")
		updateShown()
	end)
	size:SetPoint("TOPLEFT", 266, -178)

	local help = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	help:SetPoint("TOPLEFT", 12, -240)
	help:SetWidth(376)
	help:SetJustifyH("LEFT")
	help:SetText(HELP)

	window:SetScript("OnShow", function()
		if not InCombatLockdown() then main:SetAttribute("setup", true) end
		refresh()
	end)
	window:SetScript("OnHide", function()
		listen(nil)
		if not InCombatLockdown() then main:SetAttribute("setup", nil) end
	end)
end

local function toggle()
	if InCombatLockdown() then return say("Not possible in combat.") end
	if not window then createWindow() end
	window:SetShown(not window:IsShown())
end
SLASH_PALADINBUTTON1 = "/paladinbutton"
SlashCmdList.PALADINBUTTON = toggle

main:HookScript("OnClick", function(_, click)
	if click == "RightButton" or main:GetAttribute("setup") then return end
	press = 1
	hushErrors()
end)
main:HookScript("OnMouseUp", function(_, click) if click == "RightButton" then toggle() end end)
main:RegisterForDrag("LeftButton")
main:SetScript("OnDragStart", function(self)
	if self:GetAttribute("setup") and not InCombatLockdown() then self:StartMoving() end
end)
main:SetScript("OnDragStop", function(self)
	if InCombatLockdown() then return end
	self:StopMovingOrSizing()
	local point, _, relative, x, y = self:GetPoint()
	options.place = { point, relative, x, y }
end)

--------------------------------------------------------------------------------

-- Once: the keys of 1.0 to 1.5 make way for the agreed ones, and Crusader Strike gets Ctrl+E back.
local OLD_KEYS = { "CTRL-E", "CTRL-Q", "CTRL-SHIFT-Q", "ALT-CTRL-Q" }
function moveKeys()
	if options.keysMoved then return end
	if InCombatLockdown() then return C_Timer.After(5, moveKeys) end
	local freed = {}
	for _, key in ipairs(OLD_KEYS) do
		if GetBindingAction(key):find("^CLICK PaladinButton") then
			SetBinding(key, nil)
			freed[key] = true
		end
	end
	local failed = {}
	local function give(key, command, label)
		local before = GetBindingAction(key)
		if before == command then return end
		if before ~= "" then failed[#failed + 1] = label .. " (" .. key .. " is used for " .. (GetBindingName(before) or before) .. ")"
		elseif not setKey(key, command) then failed[#failed + 1] = label end
	end
	if freed["CTRL-E"] then
		local strike
		eachBarSpell(function(name, command) if name == "Crusader Strike" then strike = strike or command end end)
		if strike then give("CTRL-E", strike, "Crusader Strike") else failed[#failed + 1] = "Crusader Strike (not on your bars)" end
	end
	give("ALT-SHIFT-Q", ACTIONS[2][1], ACTIONS[2][2])
	give("ALT-SHIFT-E", ACTIONS[3][1], ACTIONS[3][2])
	SaveBindings(GetCurrentBindingSet())
	options.keysMoved = true
	refresh()
	say("Alt+Shift+Q: Consecration on / off. Alt+Shift+E: Holy Shield on / off." .. (#failed > 0 and " Not set: " .. table.concat(failed, ", ") .. "." or ""))
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name, _, spellID)
	if event == "ADDON_LOADED" then
		if name ~= ADDON then return end
		self:UnregisterEvent("ADDON_LOADED")
		PaladinButtonOptions = type(PaladinButtonOptions) == "table" and PaladinButtonOptions or {}
		options = PaladinButtonOptions
		if options.place and not InCombatLockdown() then
			main:ClearAllPoints()
			main:SetPoint(options.place[1], UIParent, options.place[2], options.place[3], options.place[4])
		end
		updateSound()
		main:SetAttribute("offtank", options.offtank or false)
		main:SetAttribute("consecrate", options.consecrate or false)
		if SEALS[options.mode or ""] then main:SetAttribute("mode", options.mode) end
		tooltip(role, "Holy Shield: click to turn it on or off for the attack key. Off is for off-tanking.")
		tooltip(consecrate, "Consecration: click to turn it on or off for the attack key.")
		tooltip(main, "Paladin Button: the seal you chose. Right-click for settings and help.")
		main:HookScript("OnAttributeChanged", function(_, attribute)
			if attribute == "mode" then
				options.mode = main:GetAttribute("mode")
				updateIcons()
			end
			if attribute == "consecrate" then
				options.consecrate = main:GetAttribute("consecrate") or nil
				updateRow()
			end
			if attribute == "offtank" then
				options.offtank = main:GetAttribute("offtank") or nil
				updateRow()
			end
		end)
		view:SetScript("OnUpdate", animate)
		for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
			"SPELL_UPDATE_COOLDOWN", "PLAYER_DEAD", "UPDATE_BINDINGS", "ACTIONBAR_SLOT_CHANGED" }) do self:RegisterEvent(e) end
		self:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
		self:RegisterUnitEvent("UNIT_HEALTH", "player")
		self:RegisterUnitEvent("UNIT_AURA", "player")
		self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
	elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_HEALTH" then
		updateHints()
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		noteCast(spellID)
		log(spellID)
	elseif event == "SPELL_UPDATE_COOLDOWN" then
		updateCooldowns()
	elseif event == "UNIT_AURA" then
		readSeal()
	elseif event == "PLAYER_DEAD" then
		active = false
	elseif event == "UPDATE_BINDINGS" or event == "ACTIONBAR_SLOT_CHANGED" then
		updateIcons()
		findKeysSoon()
	elseif event == "PLAYER_REGEN_DISABLED" then
		-- this comes just before the fight locks the buttons
		if window then window:Hide() end
		main:SetAttribute("setup", nil)
		main:SetAttribute("lead", LEAD)
	else
		writeMacros()
		readSeal()
		updateIcons()
		updateCooldowns()
		updateShown()
		if event == "PLAYER_ENTERING_WORLD" then C_Timer.After(2, moveKeys) end
		findKeysSoon()
	end
end)

-- Used by the offline test only.
if PALADINBUTTON_TEST then
	PALADINBUTTON_TEST = { cells = byName, edge = edge, fill = fill, glow = glow, current = current, mana = manaHint, health = healthHint, track = track, row = row, role = roleText, next = nextSpell, markers = markers, sweep = sweep, ready = isReady,
		seal = function() return active end }
end
