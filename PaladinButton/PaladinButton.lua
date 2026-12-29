-- Paladin Button. Every press tries one spell; the next press tries the next one, so a spell on
-- cooldown costs one press and never holds up the others. The game doesn't let addons choose by
-- mana, health or buffs in combat, so the player chooses the seal.

local ADDON = ...
if select(2, UnitClass("player")) ~= "PALADIN" then return end

local options
local function say(text) DEFAULT_CHAT_FRAME:AddMessage("|cff9aa7b5Paladin Button:|r " .. text) end

local SEALS = { R = "Seal of Righteousness", W = "Seal of Wisdom", L = "Seal of Light" }
local ACTIONS = {
	{ "CLICK PaladinButtonMain:LeftButton", "Attack", "Hold Shift to add Consecration." },
	{ "CLICK PaladinButtonMain:Consecrate", "Attack with Consecration", "Only needed if Shift plus the attack key is used for something else." },
	{ "CLICK PaladinButtonSeal:LeftButton", "Switch seal", "Righteousness or Wisdom. Hold Shift for Light. Press twice to put the same seal up again." },
	{ "CLICK PaladinButtonSeal:Light", "Seal of Light", "Only needed if Shift plus the seal key is used for something else." },
	{ "CLICK PaladinButtonJudge:LeftButton", "Judge Wisdom", "Press until it's judged, then go on attacking. Hold Shift for Crusader." },
	{ "CLICK PaladinButtonJudge:Crusader", "Judge Crusader", "Only needed if Shift plus the judge key is used for something else." },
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
local main, seal, judge = secureButton("PaladinButtonMain"), secureButton("PaladinButtonSeal"), secureButton("PaladinButtonJudge")

-- Which spell each press tries. J: seal and Judgement, H: Holy Strike, S: Holy Shield, C: Consecration.
-- With Wisdom and Light J is the seal and three Holy Strikes, so it holds H already.
main:SetAttribute("mode", "R")
main:SetAttribute("variant", 1)
main:SetAttribute("order-R", "JHSH")
main:SetAttribute("order-W", "JS")
main:SetAttribute("order-L", "JS")
main:SetAttribute("with-R", "CJCHCS")
main:SetAttribute("with-W", "CJCS")
main:SetAttribute("with-L", "CJCS")
main:SetAttribute("head", "/targetenemy [noharm][dead]\n/startattack [harm,nodead]\n")

-- "variant" is a number in the sequence's reset part. The game remembers the place in a sequence by
-- its text, so another number starts at the seal again. Restricted code may not contain braces.
SecureHandlerWrapScript(main, "OnClick", main, [[
	if button == "RightButton" or self:GetAttribute("setup") then return false end
	local mode = self:GetAttribute("mode")
	local list = self:GetAttribute(((button == "Consecrate" or IsShiftKeyDown()) and "with-" or "order-") .. mode)
	local step = (self:GetAttribute("step") or 0) + 1
	if step > strlen(list) then step = 1 end
	local slot = strsub(list, step, step)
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

local START_AT_SEAL = [[
	if owner:GetAttribute("used") then
		owner:SetAttribute("variant", owner:GetAttribute("variant") + 1)
		owner:SetAttribute("used", nil)
	end
	owner:SetAttribute("step", 0)
]]
SecureHandlerWrapScript(seal, "OnClick", main, [[
	local mode = "R"
	if button == "Light" or IsShiftKeyDown() then mode = "L"
	elseif owner:GetAttribute("mode") == "R" then mode = "W" end
	owner:SetAttribute("mode", mode)
]] .. START_AT_SEAL)
SecureHandlerWrapScript(judge, "OnClick", main, [[
	local crusader = button == "Crusader" or IsShiftKeyDown()
	self:SetAttribute("macrotext", owner:GetAttribute("head") .. owner:GetAttribute(crusader and "judge-C" or "judge-W"))
]] .. START_AT_SEAL)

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
	for _, mode in ipairs({ "W", "L" }) do
		main:SetAttribute("seal-" .. mode, "/castsequence reset=combat/# " .. table.concat({ ranked(SEALS[mode]), strike, strike, strike }, ", "))
	end
	main:SetAttribute("judge-W", "/castsequence reset=8/target/combat " .. ranked(SEALS.W) .. ", " .. judgement .. ", null")
	main:SetAttribute("judge-C", "/castsequence reset=8/target/combat " .. ranked("Seal of the Crusader") .. ", " .. judgement .. ", null")
end

--------------------------------------------------------------------------------
-- What's on the screen: the chosen seal, and small icons at the sides when another one would help
--------------------------------------------------------------------------------

main:SetSize(40, 40)
main:SetPoint("CENTER", 0, -180)
main:SetMovable(true)
main:SetClampedToScreen(true)
local edge = main:CreateTexture(nil, "BACKGROUND")
edge:SetPoint("TOPLEFT", -1, 1)
edge:SetPoint("BOTTOMRIGHT", 1, -1)
edge:SetColorTexture(0, 0, 0, .7)

local function spellIcon(size)
	local t = main:CreateTexture(nil, "ARTWORK")
	t:SetSize(size, size)
	t:SetTexCoord(.08, .92, .08, .92)
	return t
end
local current, manaHint, healthHint = spellIcon(40), spellIcon(20), spellIcon(20)
current:SetPoint("CENTER")
manaHint:SetPoint("RIGHT", main, "LEFT", -4, 0)
healthHint:SetPoint("LEFT", main, "RIGHT", 4, 0)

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
local MANA = Enum.PowerType.Mana

local function updateHints()
	local h = HINTS[main:GetAttribute("mode")]
	if options.noHints or UnitIsDeadOrGhost("player") then
		manaHint:SetAlpha(0)
		healthHint:SetAlpha(0)
		return
	end
	manaHint:SetAlpha(UnitPowerPercent("player", MANA, false, h[2]))
	healthHint:SetAlpha(UnitHealthPercent("player", true, h[4]))
end

local function updateIcons()
	local mode = main:GetAttribute("mode")
	local h = HINTS[mode]
	current:SetTexture(C_Spell.GetSpellTexture(SEALS[mode]))
	manaHint:SetTexture(C_Spell.GetSpellTexture(SEALS[h[1]]))
	healthHint:SetTexture(C_Spell.GetSpellTexture(SEALS[h[3]]))
	updateHints()
end

local function updateShown()
	if InCombatLockdown() then return end
	main:SetAlpha(options.hidden and 0 or 1)
	main:EnableMouse(not options.hidden)
end

--------------------------------------------------------------------------------
-- Settings and help
--------------------------------------------------------------------------------

local window, listening
local rows = {}

local HELP = "Keep pressing the attack key. Each press tries one spell: seal or Judgement, Holy Strike, Holy Shield. After a Judgement it puts the seal up again.\n\n"
	.. "With Wisdom or Light it doesn't judge, so the seal stays up.\n\n"
	.. "The big icon is the seal you chose. A small icon on the left means your mana suggests another seal (Wisdom under 25%, back at 40%). One on the right is about your health (Light under 50%, back at 85%).\n\n"
	.. "It can't see your buffs. If the seal ran out and nothing gets judged, press the seal key twice.\n\n"
	.. "Consecration also hits enemies under crowd control: only hold Shift when none are near.\n\n"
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
		local shifted = GetBindingAction("SHIFT-" .. key)
		if listening % 2 == 1 and shifted ~= "" then
			say("Shift with that key is used for " .. (GetBindingName(shifted) or shifted) .. ", so set a key for \"" .. ACTIONS[listening + 1][2] .. "\" too.")
		end
	else
		setKey(key, before ~= "" and before or nil)
		say("The game didn't accept " .. GetBindingText(key) .. ".")
	end
	SaveBindings(GetCurrentBindingSet())
	listen(nil)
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
	window:SetSize(400, 520)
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
				return listen(nil)
			end
			listen(i)
		end)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetPoint("TOPRIGHT", -12, -40 - (i - 1) * 26)
		tooltip(b, action[3] .. "\n\nClick, then press the key. Escape cancels, right-click removes the key.")
		rows[i] = b
	end

	local function option(x, name, on, off, tip, after)
		local b
		b = button(window, 122, "", function()
			if InCombatLockdown() then return say("Not possible in combat.") end
			options[name] = not options[name] or nil
			b:SetText(options[name] and off or on)
			after()
		end)
		b:SetText(options[name] and off or on)
		b:SetPoint("TOPLEFT", x, -204)
		tooltip(b, tip)
	end
	option(12, "hidden", "Hide button", "Show button", "Hides the button on the screen. The keys keep working.", updateShown)
	option(139, "noHints", "Hide hints", "Show hints", "The small icons that suggest another seal because of your mana or health.", updateHints)
	option(266, "noTooltips", "Hide tooltips", "Show tooltips", "Explanations like this one.", function() GameTooltip:Hide() end)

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

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
	if event == "ADDON_LOADED" then
		if name ~= ADDON then return end
		self:UnregisterEvent("ADDON_LOADED")
		PaladinButtonOptions = type(PaladinButtonOptions) == "table" and PaladinButtonOptions or {}
		options = PaladinButtonOptions
		if options.place and not InCombatLockdown() then
			main:ClearAllPoints()
			main:SetPoint(options.place[1], UIParent, options.place[2], options.place[3], options.place[4])
		end
		tooltip(main, "Paladin Button: the seal you chose. Right-click for settings and help.")
		main:HookScript("OnAttributeChanged", function(_, attribute) if attribute == "mode" then updateIcons() end end)
		for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do self:RegisterEvent(e) end
		self:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
		self:RegisterUnitEvent("UNIT_HEALTH", "player")
	elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_HEALTH" then
		updateHints()
	elseif event == "PLAYER_REGEN_DISABLED" then
		-- this comes just before the fight locks the buttons
		if window then window:Hide() end
		main:SetAttribute("setup", nil)
	else
		writeMacros()
		updateIcons()
		updateShown()
	end
end)
