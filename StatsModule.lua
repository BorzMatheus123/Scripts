-- ========================================================================
-- StatsModule.lua
-- Módulo para gerenciar estatísticas dos itens
-- ========================================================================

-- Importar módulos
local ConfigModule = require(script.Parent.ConfigModule)

local StatsModule = {}

-- Fonte
local FONT_SOURCE_SANS_BOLD = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.Bold)

function StatsModule.displayStats(item, itemType, statsSlashersFrame, statsHeroesFrame, statsGearsFrame)
	if not item then
		warn("Item é nulo em displayStats")
		return
	end
	local settingsFolder = item:FindFirstChild("SettingsItem")
	if not settingsFolder then
		warn("SettingsItem não encontrado para o item: " .. item.Name)
		return
	end

	local rarity = ConfigModule.getSetting(item, "Rarity", "UNKNOWN")

	statsSlashersFrame.Visible = false
	statsHeroesFrame.Visible = false
	statsGearsFrame.Visible = false

	local targetFrame
	if itemType == "slasher" then
		targetFrame = statsSlashersFrame
	elseif itemType == "hero" then
		targetFrame = statsHeroesFrame
	elseif itemType == "gear" then
		targetFrame = statsGearsFrame
	else
		return
	end

	targetFrame.Visible = true

	local skinLabel = targetFrame:FindFirstChild("Skin")
	if skinLabel then
		skinLabel.Text = string.format('SKIN: <font face="SourceSansBold">%s</font>', item.Name)
		skinLabel.RichText = true
	end

	local rarityLabel = targetFrame:FindFirstChild("Rarity")
	if rarityLabel then
		local rarityColor = ConfigModule.rarityColors[rarity] or ConfigModule.rarityColors["UNKNOWN"]
		local colorHex = string.format("#%02X%02X%02X", 
			math.floor(rarityColor.R * 255), 
			math.floor(rarityColor.G * 255), 
			math.floor(rarityColor.B * 255))

		rarityLabel.Text = string.format('RARITY: <font color="%s">%s</font>', colorHex, rarity)
		rarityLabel.RichText = true
	end

	if itemType == "slasher" then
		StatsModule._displaySlasherStats(item, targetFrame)
	elseif itemType == "hero" then
		StatsModule._displayHeroStats(item, targetFrame)
	elseif itemType == "gear" then
		StatsModule._displayGearStats(item, targetFrame)
	end
end

local function colorToHex(color)
	return string.format("#%02X%02X%02X", 
		math.floor(color.R * 255), 
		math.floor(color.G * 255), 
		math.floor(color.B * 255))
end

local function createStatText(label, value, color)
	local colorHex = colorToHex(color)
	return string.format('%s: <font face="SourceSansBold" color="%s">%s</font>', label, colorHex, value)
end

local function setStatLabel(label, text)
	if label then
		label.Text = text
		label.RichText = true
	end
end

-- ===================== SKIN =====================
function StatsModule._displaySlasherStats(item, targetFrame)

	local walkSpeed = ConfigModule.getSetting(item, "WalkSpeed", 0)
	local powerDuration = ConfigModule.getSetting(item, "PowerDuration", 0)
	local powerCooldown = ConfigModule.getSetting(item, "PowerCooldown", 0)
	local attackSpeed = ConfigModule.getSetting(item, "AttackSpeed", 0)
	local damage = ConfigModule.getSetting(item, "Damage", 0)
	local powerRange = ConfigModule.getSetting(item, "PowerRange", 0)
	local powerDamage = ConfigModule.getSetting(item, "PowerDamage", 0)
	local criticalDamage = ConfigModule.getSetting(item, "CritDamage", 0)
	local criticalChance = ConfigModule.getSetting(item, "CritChance", 0)

	setStatLabel(targetFrame:FindFirstChild("AttackSpeed"),
		createStatText("ATTACK SPEED", tostring(attackSpeed) .. "s", ConfigModule.getAttackSpeedColor(attackSpeed)))

	setStatLabel(targetFrame:FindFirstChild("Damage"),
		createStatText("DAMAGE", tostring(damage), ConfigModule.getDamageColor(damage)))

	setStatLabel(targetFrame:FindFirstChild("WalkSpeed"),
		createStatText("WALK SPEED", tostring(walkSpeed), ConfigModule.getWalkSpeedColor(walkSpeed)))

	setStatLabel(targetFrame:FindFirstChild("PowerCooldown"),
		createStatText("POWER COOLDOWN", powerCooldown .. "s", ConfigModule.getPowerCooldownColor(powerCooldown)))

	setStatLabel(targetFrame:FindFirstChild("PowerDuration"),
		createStatText("POWER DURATION", powerDuration .. "s", ConfigModule.getPowerDurationColor(powerDuration)))

	setStatLabel(targetFrame:FindFirstChild("PowerRange"),
		createStatText("POWER RANGE", tostring(powerRange) .. "m", ConfigModule.getPowerRangeColor(powerRange)))

	setStatLabel(targetFrame:FindFirstChild("PowerDamage"),
		createStatText("POWER DAMAGE", tostring(powerDamage), ConfigModule.getPowerDamageColor(powerDamage)))

	setStatLabel(targetFrame:FindFirstChild("CritDamage"),
		createStatText("CRIT DAMAGE", tostring(criticalDamage) .. "x", ConfigModule.getCriticalDamageColor(criticalDamage)))

	setStatLabel(targetFrame:FindFirstChild("CritChance"),
		createStatText("CRIT CHANCE", tostring(criticalChance) .. "%", ConfigModule.getCriticalChanceColor(criticalChance)))
end

-- ===================== HERO =====================
function StatsModule._displayHeroStats(item, targetFrame)

	local walkSpeed = ConfigModule.getSetting(item, "WalkSpeed", 0)
	local power = ConfigModule.getSetting(item, "Power", 0)
	local powerDuration = ConfigModule.getSetting(item, "PowerDuration", 0)
	local powerCooldown = ConfigModule.getSetting(item, "PowerCooldown", 0)
	local health = ConfigModule.getSetting(item, "Health", 0)
	local stamina = ConfigModule.getSetting(item, "Stamina", 0)
	local powerRange = ConfigModule.getSetting(item, "PowerRange", 0)
	local powerDamage = ConfigModule.getSetting(item, "PowerDamage", 0)

	setStatLabel(targetFrame:FindFirstChild("Health"),
		createStatText("HEALTH", tostring(health), ConfigModule.getHealthColor(health)))

	setStatLabel(targetFrame:FindFirstChild("WalkSpeed"),
		createStatText("WALK SPEED", tostring(walkSpeed), ConfigModule.getWalkSpeedColor(walkSpeed)))

	setStatLabel(targetFrame:FindFirstChild("PowerCooldown"),
		createStatText("POWER COOLDOWN", powerCooldown .. "s", ConfigModule.getPowerCooldownColor(powerCooldown)))

	setStatLabel(targetFrame:FindFirstChild("PowerDuration"),
		createStatText("POWER DURATION", powerDuration .. "s", ConfigModule.getPowerDurationColor(powerDuration)))

	setStatLabel(targetFrame:FindFirstChild("Stamina"),
		createStatText("STAMINA", tostring(stamina), ConfigModule.getStaminaColor(stamina)))

	setStatLabel(targetFrame:FindFirstChild("Power"),
		createStatText("POWER", tostring(power), Color3.fromRGB(255, 255, 255)))

	setStatLabel(targetFrame:FindFirstChild("PowerRange"),
		createStatText("POWER RANGE", tostring(powerRange) .. "m", ConfigModule.getPowerRangeColor(powerRange)))

	setStatLabel(targetFrame:FindFirstChild("PowerDamage"),
		createStatText("POWER DAMAGE", tostring(powerDamage), ConfigModule.getPowerDamageColor(powerDamage)))
end

-- ===================== GEAR =====================
function StatsModule._displayGearStats(item, targetFrame)

	local cooldown = ConfigModule.getSetting(item, "Cooldown", 0)
	local duration = ConfigModule.getSetting(item, "Duration", 0)

	setStatLabel(targetFrame:FindFirstChild("Cooldown"),
		createStatText("COOLDOWN", tostring(cooldown) .. "s", ConfigModule.getCooldownColor(cooldown)))

	setStatLabel(targetFrame:FindFirstChild("Duration"),
		createStatText("DURATION", tostring(duration) .. "s", ConfigModule.getDurationColor(duration)))
end

return StatsModule