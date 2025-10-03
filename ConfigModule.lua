-- ========================================================================
-- ConfigModule.lua
-- Módulo para configurações e constantes
-- ========================================================================

local ConfigModule = {}

-- Cores da raridade
ConfigModule.rarityColors = {
	["COMMON"] = Color3.fromRGB(153, 149, 145),
	["UNCOMMON"] = Color3.fromRGB(46, 94, 147),
	["RARE"] = Color3.fromRGB(78, 60, 106),
	["ULTRA RARE"] = Color3.fromRGB(255, 222, 35),
	["LEGENDARY"] = Color3.fromRGB(150, 255, 243),
	["EXCLUSIVE"] = Color3.fromRGB(132, 62, 69),
	["UNKNOWN"] = Color3.fromRGB(255, 255, 255)
}

function ConfigModule.getWalkSpeedColor(walkSpeed)
	local speed = tonumber(walkSpeed) or 0
	if speed < 15 then
		return Color3.fromRGB(255, 0, 0)
	elseif speed == 15 then
		return Color3.fromRGB(255, 255, 255)
	else
		return Color3.fromRGB(0, 255, 0)
	end
end

function ConfigModule.getPowerCooldownColor(powerCooldown)
	local cooldown = tonumber(powerCooldown) or 0
	if cooldown > 15 then
		return Color3.fromRGB(255, 0, 0)
	elseif cooldown < 5 then
		return Color3.fromRGB(0, 255, 0)
	else
		return Color3.fromRGB(255, 255, 255)
	end
end

function ConfigModule.getPowerDurationColor(powerDuration)
	local duration = tonumber(powerDuration) or 0
	if duration < 3 then
		return Color3.fromRGB(255, 0, 0)
	elseif duration > 7 then
		return Color3.fromRGB(0, 255, 0)
	else
		return Color3.fromRGB(255, 255, 255)
	end
end

function ConfigModule.getDurationColor(duration)
	local dur = tonumber(duration) or 0
	if dur < 3 then
		return Color3.fromRGB(255, 0, 0)
	elseif dur > 7 then
		return Color3.fromRGB(0, 255, 0)
	else
		return Color3.fromRGB(255, 255, 255)
	end
end

function ConfigModule.getAttackSpeedColor(attackSpeed)
	local speed = tonumber(attackSpeed) or 0
	if speed < 1 then
		return Color3.fromRGB(255, 0, 0)
	elseif speed == 1 then
		return Color3.fromRGB(255, 255, 255)
	else
		return Color3.fromRGB(0, 255, 0)
	end
end

function ConfigModule.getDamageColor(damage)
	local dmg = tonumber(damage) or 0
	if dmg < 25 then
		return Color3.fromRGB(255, 0, 0)
	elseif dmg == 25 then
		return Color3.fromRGB(255, 255, 255)
	else
		return Color3.fromRGB(0, 255, 0)
	end
end

function ConfigModule.getCriticalChanceColor(criticalChance)
	local chance = tonumber(criticalChance) or 0
	if chance < 10 then
		return Color3.fromRGB(255, 0, 0)
	elseif chance <= 15 then
		return Color3.fromRGB(255, 255, 255)
	else
		return Color3.fromRGB(0, 255, 0)
	end
end

function ConfigModule.getCriticalDamageColor(criticalDamage)
	local damage = tonumber(criticalDamage) or 0
	if damage < 1.25 then
		return Color3.fromRGB(255, 0, 0)
	elseif damage <= 1.5 then
		return Color3.fromRGB(255, 255, 255)
	else
		return Color3.fromRGB(0, 255, 0)
	end
end

function ConfigModule.getHealthColor(health)
	local hp = tonumber(health) or 0
	if hp < 100 then
		return Color3.fromRGB(255, 0, 0)
	elseif hp == 100 then
		return Color3.fromRGB(255, 255, 255)
	else
		return Color3.fromRGB(0, 255, 0)
	end
end

function ConfigModule.getCooldownColor(cooldown)
	local cd = tonumber(cooldown) or 0
	if cd > 10 then
		return Color3.fromRGB(255, 0, 0)
	elseif cd < 5 then
		return Color3.fromRGB(0, 255, 0)
	else
		return Color3.fromRGB(255, 255, 255)
	end
end

function ConfigModule.getStaminaColor(stamina)
	local cd = tonumber(stamina) or 0
	if cd < 150 then
		return Color3.fromRGB(255, 0, 0)
	elseif cd > 200 then
		return Color3.fromRGB(0, 255, 0)
	else
		return Color3.fromRGB(255, 255, 255)
	end
end

function ConfigModule.getPowerRangeColor(powerRange)
	local range = tonumber(powerRange) or 0
	if range < 10 then
		return Color3.fromRGB(255, 0, 0)
	elseif range <= 20 then
		return Color3.fromRGB(255, 255, 255)
	else
		return Color3.fromRGB(0, 255, 0)
	end
end

function ConfigModule.getPowerDamageColor(powerDamage)
	local damage = tonumber(powerDamage) or 0
	if damage < 50 then
		return Color3.fromRGB(255, 0, 0)
	elseif damage <= 100 then
		return Color3.fromRGB(255, 255, 255)
	else
		return Color3.fromRGB(0, 255, 0)
	end
end

function ConfigModule.getSetting(item, settingName, defaultValue)
	local settingsFolder = item:FindFirstChild("SettingsItem")
	if settingsFolder then
		return settingsFolder:GetAttribute(settingName) or defaultValue
	end
	return defaultValue
end

return ConfigModule