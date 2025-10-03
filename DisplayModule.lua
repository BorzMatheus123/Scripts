-- ========================================================================
-- DisplayModule.lua
-- Módulo para gerenciar a exibição visual dos itens no inventário
-- ========================================================================

local TweenService = game:GetService("TweenService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

-- Importar módulos
local ConfigModule = require(script.Parent.ConfigModule)
local DisplayModule = {}

local player = Players.LocalPlayer
local currentPlayingSound = nil

-- ========================================================================
-- UTILITÁRIOS GERAIS
-- ========================================================================

function DisplayModule.updateLabelWithTween(label, newText, textColor, callback)
	local fadeOut = TweenService:Create(
		label,
		TweenInfo.new(0.5, Enum.EasingStyle.Linear),
		{ TextTransparency = 1 }
	)
	fadeOut:Play()
	fadeOut.Completed:Connect(function()
		label.Text = newText
		if textColor then
			label.TextColor3 = textColor
		end
		local fadeIn = TweenService:Create(
			label,
			TweenInfo.new(0.5, Enum.EasingStyle.Linear),
			{ TextTransparency = 0 }
		)
		fadeIn:Play()
		if callback then
			fadeIn.Completed:Connect(callback)
		end
	end)
end

local function clearDisplay(displayPath)
	local display = game.Workspace.Inventory:FindFirstChild(displayPath)
	if display then
		for _, child in ipairs(display:GetChildren()) do
			if not child:IsA("Folder") and not child:IsA("Part") then
				child:Destroy()
			end
		end
	end
end


local function anchorModel(displayModel)
	if displayModel:IsA("Model") and displayModel.PrimaryPart then
		displayModel.PrimaryPart.Anchored = true
	else
		for _, part in pairs(displayModel:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Anchored = true
				break
			end
		end
	end
end

local function positionModel(displayModel, targetCFrame, objectName)
	if displayModel:IsA("Model") then
		if displayModel.PrimaryPart then
			displayModel:SetPrimaryPartCFrame(targetCFrame)
		else
			local firstPart = displayModel:FindFirstChildWhichIsA("BasePart")
			if firstPart then
				displayModel.PrimaryPart = firstPart
				displayModel:SetPrimaryPartCFrame(targetCFrame)
				print("PrimaryPart definido automaticamente para '" .. objectName .. "': " .. firstPart.Name)
			else
				warn("Nenhuma BasePart encontrada em " .. objectName .. " para posicionamento!")
				displayModel:Destroy()
				return false
			end
		end
	else
		displayModel.CFrame = targetCFrame
	end
	return true
end

-- ========================================================================
-- SISTEMA DE SOM
-- ========================================================================

function DisplayModule.playItemSound(item, itemType)
	if currentPlayingSound then
		currentPlayingSound:Stop()
		currentPlayingSound:Destroy()
		currentPlayingSound = nil
	end

	local soundContainer = nil
	local soundName = itemType == "slasher" and "SlasherSound" or "SurvivorSound"

	-- Para personagens (slasher/hero), procurar no HumanoidRootPart
	if itemType == "slasher" or itemType == "hero" then
		soundContainer = item:FindFirstChild("HumanoidRootPart")
		if not soundContainer then
			warn("HumanoidRootPart não encontrado para o item: " .. item.Name)
			return
		end
	else
		soundContainer = item:FindFirstChild("Handle")

		if not soundContainer then
			soundContainer = item:FindFirstChildWhichIsA("BasePart")
		end

		if not soundContainer and itemType == "gear" then
			local costumesFolder = item:FindFirstChild("Costumes")
			if costumesFolder then
				local defaultCostume = costumesFolder:FindFirstChild("DEFAULT")
				if defaultCostume then
					soundContainer = defaultCostume:FindFirstChildWhichIsA("BasePart") or defaultCostume:FindFirstChild("Handle")
				end
			end
		end

		if not soundContainer then
			soundContainer = item
		end
	end

	local sound = soundContainer:FindFirstChild(soundName)

	if not sound then

		if itemType == "gear" then
			sound = soundContainer:FindFirstChild("GearSound") or 
				soundContainer:FindFirstChild("Sound") or
				soundContainer:FindFirstChild("EquipSound")
		elseif itemType == "lamp" then
			sound = soundContainer:FindFirstChild("LampSound") or 
				soundContainer:FindFirstChild("Sound") or
				soundContainer:FindFirstChild("FlashlightSound")
		end
	end

	if sound and sound:IsA("Sound") then
		local previewSound = sound:Clone()
		previewSound.Parent = player.PlayerGui
		previewSound:Play()
		currentPlayingSound = previewSound
		previewSound.Ended:Connect(function()
			if currentPlayingSound == previewSound then
				currentPlayingSound:Destroy()
				currentPlayingSound = nil
			end
		end)
		print("Som reproduzido para " .. itemType .. ": " .. item.Name)
	else
		print("Som não encontrado para o item: " .. item.Name .. " (Tipo: " .. itemType .. ")")
	end
end


function DisplayModule.playSandEffect()
	local sandEffect = game.Workspace.Inventory:FindFirstChild("SandEffect")
	if not sandEffect then
		warn("SandEffect não encontrado em Workspace.Inventory!")
		return
	end

	local particleEmitter = sandEffect:FindFirstChild("ParticleEmitter")
	local sandSound = sandEffect:FindFirstChild("SandSound")

	if particleEmitter then
		particleEmitter.Enabled = true
		spawn(function()
			wait(2)
			if particleEmitter then
				particleEmitter.Enabled = false
			end
		end)
	else
		warn("ParticleEmitter não encontrado em SandEffect!")
	end

	if sandSound and sandSound:IsA("Sound") then
		local soundClone = sandSound:Clone()
		soundClone.Parent = player.PlayerGui
		soundClone:Play()
		soundClone.Ended:Connect(function()
			soundClone:Destroy()
		end)
	else
		warn("SandSound não encontrado em SandEffect!")
	end
end

-- ========================================================================
-- SISTEMA DE LABELS (NOME E RARIDADE)
-- ========================================================================

local function setupNameAndRarityLabels(displayPath, object)
	local display = game.Workspace.Inventory:FindFirstChild(displayPath)
	if not display then
		warn(displayPath .. " não encontrado em Workspace.Inventory")
		return
	end

	-- Setup do Nome
	local namePart = display:FindFirstChild("Name")
	if namePart then
		local nameSurfaceGui = namePart:FindFirstChild("SurfaceGui")
		if nameSurfaceGui then
			nameSurfaceGui.Enabled = true
			local nameTextLabel = nameSurfaceGui:FindFirstChild("TextLabel")
			if nameTextLabel then
				nameTextLabel.Text = object.Name
			else
				warn("TextLabel não encontrado na SurfaceGui do Name em " .. displayPath)
			end
		else
			warn("SurfaceGui não encontrada na parte Name do " .. displayPath)
		end
	else
		warn("Parte Name não encontrada no " .. displayPath)
	end

	-- Setup da Raridade
	local rarityPart = display:FindFirstChild("Rarity")
	if rarityPart then
		local raritySurfaceGui = rarityPart:FindFirstChild("SurfaceGui")
		if raritySurfaceGui then
			raritySurfaceGui.Enabled = true
			local rarityTextLabel = raritySurfaceGui:FindFirstChild("TextLabel")
			if rarityTextLabel then
				local rarityValue = ConfigModule.getSetting(object, "Rarity", "UNKNOWN")
				rarityTextLabel.Text = rarityValue
				rarityTextLabel.TextColor3 = ConfigModule.rarityColors[rarityValue] or ConfigModule.rarityColors["UNKNOWN"]
			else
				warn("TextLabel não encontrado na SurfaceGui do Rarity em " .. displayPath)
			end
		else
			warn("SurfaceGui não encontrada na parte Rarity do " .. displayPath)
		end
	else
		warn("Parte Rarity não encontrada no " .. displayPath)
	end
end

local function clearNameAndRarityLabels(displayPath)
	local display = game.Workspace.Inventory:FindFirstChild(displayPath)
	if not display then return end

	-- Clear Nome
	local namePart = display:FindFirstChild("Name")
	if namePart then
		local nameSurfaceGui = namePart:FindFirstChild("SurfaceGui")
		if nameSurfaceGui then
			nameSurfaceGui.Enabled = false
			local nameTextLabel = nameSurfaceGui:FindFirstChild("TextLabel")
			if nameTextLabel then
				nameTextLabel.Text = ""
			end
		end
	end

	-- Clear Raridade
	local rarityPart = display:FindFirstChild("Rarity")
	if rarityPart then
		local raritySurfaceGui = rarityPart:FindFirstChild("SurfaceGui")
		if raritySurfaceGui then
			raritySurfaceGui.Enabled = false
			local rarityTextLabel = raritySurfaceGui:FindFirstChild("TextLabel")
			if rarityTextLabel then
				rarityTextLabel.Text = ""
				rarityTextLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			end
		end
	end
end

-- ========================================================================
-- SISTEMA DE CLONAGEM E POSICIONAMENTO DE PERSONAGEM
-- ========================================================================

local function createCharacterClone(displayPath)
	local character = player.Character
	if not character then
		warn("Character não encontrado")
		return nil
	end

	character.Archivable = true
	local displayModel = character:Clone()
	character.Archivable = false

	local display = game.Workspace.Inventory:FindFirstChild(displayPath)
	if not display then
		warn(displayPath .. " não encontrado em Workspace.Inventory")
		displayModel:Destroy()
		return nil
	end

	displayModel.Parent = display

	-- Posicionar modelo
	if not positionModel(displayModel, display.CFrame, "Character Clone") then
		return nil
	end

	-- Configurar física e ancoragem
	for _, part in pairs(displayModel:GetDescendants()) do
		if part:IsA("BasePart") then
			PhysicsService:SetPartCollisionGroup(part, "TrajeDuringAnimation")
		end
	end

	anchorModel(displayModel)

	return displayModel
end

local function equipItemOnCharacter(characterClone, object, itemType)
	if not characterClone or not object then
		warn("Character clone ou objeto é nil")
		return false
	end

	-- Encontrar a parte do item para equipar
	local itemPart = nil
	local itemToEquip = object.Name

	if itemType == "gear" then
		-- Para gears, pode ter costumes ou ser um item simples
		local costumesFolder = object:FindFirstChild("Costumes")
		if costumesFolder then
			-- Gear com costumes - pegar o item DEFAULT ou primeiro costume
			local defaultCostume = costumesFolder:FindFirstChild("DEFAULT")
			if defaultCostume then
				itemPart = defaultCostume:FindFirstChildWhichIsA("BasePart") or defaultCostume:FindFirstChild("Handle")
			else
				-- Pegar primeiro costume disponível
				local firstCostume = costumesFolder:GetChildren()[1]
				if firstCostume then
					itemPart = firstCostume:FindFirstChildWhichIsA("BasePart") or firstCostume:FindFirstChild("Handle")
				end
			end
		else
			-- Gear simples
			itemPart = object:FindFirstChildWhichIsA("BasePart") or object:FindFirstChild("Handle")
		end
	elseif itemType == "lamp" then
		itemPart = object:FindFirstChildWhichIsA("BasePart") or object:FindFirstChild("Handle") or object:FindFirstChild("Lamp")
	end

	if not itemPart then
		warn("Parte do item não encontrada para equipar: " .. object.Name)
		return false
	end

	-- Clonar o item
	local itemClone = itemPart:Clone()
	itemClone.Parent = characterClone
	itemClone.Anchored = false
	itemClone.CanCollide = false

	-- Aplicar posicionamento baseado no tipo e script do item
	local success = false

	if itemType == "gear" then
		success = DisplayModule._applyGearPositioning(characterClone, itemClone, object)
	elseif itemType == "lamp" then
		success = DisplayModule._applyLampPositioning(characterClone, itemClone, object)
	end

	if not success then
		itemClone:Destroy()
		return false
	end

	return true
end

-- ========================================================================
-- POSICIONAMENTO ESPECÍFICO POR TIPO DE ITEM
-- ========================================================================

-- Configurações de posicionamento padrão
local DEFAULT_POSITIONING = {
	gear = {
		attachTo = "RightHand",
		offset = CFrame.new(0.082, -0.245, -0.964),
		rotation = CFrame.Angles(math.rad(0), math.rad(-180), math.rad(-90))
	},
	lamp = {
		attachTo = "LowerTorso",
		offset = CFrame.new(-1.0, -0.5, -0.35),
		rotation = CFrame.Angles(0, math.rad(60), 0)
	}
}

local function getItemPositioning(itemObject, itemType)
	-- Primeiro, tentar encontrar configuração específica no item
	local positioningConfig = itemObject:FindFirstChild("DisplayPositioning")
	if positioningConfig then
		local config = {}

		-- Buscar configurações específicas
		local attachToPart = positioningConfig:FindFirstChild("AttachTo")
		if attachToPart and attachToPart:IsA("StringValue") then
			config.attachTo = attachToPart.Value
		end

		local offsetConfig = positioningConfig:FindFirstChild("Offset")
		if offsetConfig and offsetConfig:IsA("Vector3Value") then
			config.offset = CFrame.new(offsetConfig.Value)
		end

		local rotationConfig = positioningConfig:FindFirstChild("Rotation")
		if rotationConfig and rotationConfig:IsA("Vector3Value") then
			local rot = rotationConfig.Value
			config.rotation = CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
		end

		-- Usar configuração personalizada se disponível, senão usar padrão
		return {
			attachTo = config.attachTo or DEFAULT_POSITIONING[itemType].attachTo,
			offset = config.offset or DEFAULT_POSITIONING[itemType].offset,
			rotation = config.rotation or DEFAULT_POSITIONING[itemType].rotation
		}
	end

	-- Se não encontrou configuração específica, usar padrão
	return DEFAULT_POSITIONING[itemType]
end

function DisplayModule._applyGearPositioning(character, gearClone, gearObject)
	local positioning = getItemPositioning(gearObject, "gear")

	local attachPart = character:FindFirstChild(positioning.attachTo)
	if not attachPart then
		warn(positioning.attachTo .. " não encontrado no character clone para gear:", gearObject.Name)
		return false
	end

	-- Aplicar posicionamento específico
	local finalCFrame = attachPart.CFrame * positioning.offset * positioning.rotation
	gearClone.CFrame = finalCFrame

	-- Criar weld
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = attachPart
	weld.Part1 = gearClone
	weld.Parent = gearClone

	print("Gear posicionado em", positioning.attachTo, "para exibição:", gearObject.Name)
	return true
end

function DisplayModule._applyLampPositioning(character, lampClone, lampObject)
	local positioning = getItemPositioning(lampObject, "lamp")

	local attachPart = character:FindFirstChild(positioning.attachTo)
	if not attachPart then
		warn(positioning.attachTo .. " não encontrado no character clone para lamp:", lampObject.Name)
		return false
	end

	-- Aplicar posicionamento específico
	local finalCFrame = attachPart.CFrame * positioning.offset * positioning.rotation
	lampClone.CFrame = finalCFrame

	-- Criar weld
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = attachPart
	weld.Part1 = lampClone
	weld.Parent = lampClone

	-- Configurar luzes para exibição
	DisplayModule._setupLampLights(lampClone)

	print("Lamp posicionada em", positioning.attachTo, "para exibição:", lampObject.Name)
	return true
end

function DisplayModule._setupLampLights(lampClone)
	-- Procurar por luzes existentes e configurá-las
	local lightsConfigured = 0
	for _, descendant in pairs(lampClone:GetDescendants()) do
		if descendant:IsA("SpotLight") or descendant:IsA("PointLight") then
			descendant.Enabled = true
			lightsConfigured = lightsConfigured + 1
		end
	end

	-- Se não encontrou luzes, criar novas
	if lightsConfigured == 0 then
		-- Criar SpotLight
		local spotLight = Instance.new("SpotLight")
		spotLight.Name = "FlashlightBeam"
		spotLight.Brightness = 3
		spotLight.Range = 25
		spotLight.Angle = 50
		spotLight.Color = Color3.fromRGB(255, 255, 220)
		spotLight.Enabled = true
		spotLight.Face = Enum.NormalId.Front
		spotLight.Parent = lampClone

		-- Criar PointLight
		local pointLight = Instance.new("PointLight")
		pointLight.Name = "FlashlightGlow"
		pointLight.Brightness = 1
		pointLight.Range = 10
		pointLight.Color = Color3.fromRGB(255, 255, 220)
		pointLight.Enabled = true
		pointLight.Parent = lampClone

		print("Luzes criadas para a lamp na exibição")
	end
end

-- ========================================================================
-- DISPLAY PRINCIPAL
-- ========================================================================

function DisplayModule.displayInWardrobe(object, itemType, currentSkinDisplayModel)
	if not object then
		warn("Objeto é nil em displayInWardrobe para itemType: " .. tostring(itemType))
		return currentSkinDisplayModel
	end

	-- Limpar display atual
	if currentSkinDisplayModel then
		currentSkinDisplayModel:Destroy()
		currentSkinDisplayModel = nil
	end

	-- Limpar todos os displays
	clearDisplay("WardrobeDisplay")
	clearDisplay("GearsDisplay")
	clearDisplay("AudiosDisplay")
	clearDisplay("LampsDisplay")

	-- Redirecionar para função específica baseada no tipo
	if itemType == "taunt" or itemType == "deathSound" then
		currentSkinDisplayModel = DisplayModule._displaySoundLogo(object, itemType)
	elseif itemType == "slasher" or itemType == "hero" then
		currentSkinDisplayModel = DisplayModule._displaySkinOrHero(object, itemType)
	elseif itemType == "gear" then
		currentSkinDisplayModel = DisplayModule._displayGear(object, itemType)
	elseif itemType == "lamp" then
		currentSkinDisplayModel = DisplayModule._displayLamp(object, itemType)
	elseif itemType == "pose" then
		currentSkinDisplayModel = DisplayModule._displayPose(object, itemType)
	end

	return currentSkinDisplayModel
end

-- ========================================================================
-- DISPLAYS ESPECÍFICOS POR TIPO
-- ========================================================================

function DisplayModule._displaySoundLogo(object, itemType)
	local soundLogoModel = game.Workspace.Inventory:FindFirstChild("SoundLogoModel")
	if not soundLogoModel then
		warn("SoundLogoModel não encontrado em Workspace.Inventory!")
		return nil
	end

	local displayModel = soundLogoModel:Clone()
	displayModel.Name = object.Name
	displayModel.Parent = game.Workspace.Inventory.AudiosDisplay

	-- Posicionar modelo
	if not positionModel(displayModel, game.Workspace.Inventory.AudiosDisplay.CFrame, object.Name) then
		return nil
	end

	-- Ancorar modelo
	anchorModel(displayModel)

	-- Setup do botão de som
	local playSoundPart = displayModel:FindFirstChild("PlaySound", true)
	if playSoundPart then
		local playSurfaceGui = playSoundPart:FindFirstChild("SurfaceGui")
		if playSurfaceGui then
			local playButton = playSurfaceGui:FindFirstChild("Play")
			if playButton then
				local soundFolder = (itemType == "taunt" and game.ReplicatedStorage.Taunts) or 
					(itemType == "deathSound" and game.ReplicatedStorage.DeathSounds)
				local sound = soundFolder and soundFolder:FindFirstChild(object.Name)

				if sound and sound:IsA("Sound") then
					local soundClone = sound:Clone()
					soundClone.Parent = displayModel
					soundClone.PlayOnRemove = false

					playButton.MouseButton1Click:Connect(function()
						if soundClone then
							soundClone:Play()
						end
					end)

					displayModel.AncestryChanged:Connect(function()
						if not displayModel:IsDescendantOf(game) then
							if soundClone then
								soundClone:Stop()
								soundClone:Destroy()
							end
						end
					end)
				else
					warn("Som não encontrado para " .. itemType .. ": " .. object.Name)
				end
			end
		end
	end

	-- Setup dos labels internos do modelo de som
	DisplayModule._setupSoundLabels(displayModel, object)

	return displayModel
end

function DisplayModule._setupSoundLabels(displayModel, object)
	local namePart = displayModel:FindFirstChild("Name", true)
	if namePart then
		local nameSurfaceGui = namePart:FindFirstChild("SurfaceGui")
		if nameSurfaceGui then
			nameSurfaceGui.Enabled = true
			local nameTextLabel = nameSurfaceGui:FindFirstChild("TextLabel")
			if nameTextLabel then
				nameTextLabel.Text = object.Name
			end
		end
	end

	local rarityPart = displayModel:FindFirstChild("Rarity", true)
	if rarityPart then
		local raritySurfaceGui = rarityPart:FindFirstChild("SurfaceGui")
		if raritySurfaceGui then
			raritySurfaceGui.Enabled = true
			local rarityTextLabel = raritySurfaceGui:FindFirstChild("TextLabel")
			if rarityTextLabel then
				local rarityValue = ConfigModule.getSetting(object, "Rarity", "UNKNOWN")
				rarityTextLabel.Text = rarityValue
				rarityTextLabel.TextColor3 = ConfigModule.rarityColors[rarityValue] or ConfigModule.rarityColors["UNKNOWN"]
			end
		end
	end
end

function DisplayModule._displaySkinOrHero(object, itemType)
	local displayModel = object:Clone()
	local weaponsFolder = displayModel:FindFirstChild("Weapons")
	if weaponsFolder then weaponsFolder:Destroy() end

	displayModel.Parent = game.Workspace.Inventory.WardrobeDisplay

	-- Posicionar modelo
	if not positionModel(displayModel, game.Workspace.Inventory.WardrobeDisplay.CFrame, object.Name) then
		return nil
	end

	-- Configurar física e ancoragem
	for _, part in pairs(displayModel:GetDescendants()) do
		if part:IsA("BasePart") then
			PhysicsService:SetPartCollisionGroup(part, "TrajeDuringAnimation")
		end
	end

	anchorModel(displayModel)
	DisplayModule._setupAnimation(displayModel, object)

	return displayModel
end

function DisplayModule._setupAnimation(displayModel, object)
	local humanoid = displayModel:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		warn("Humanoid não encontrado em " .. displayModel.Name .. "! Verifique a estrutura do modelo.")
		displayModel:Destroy()
		return
	end

	local animateScript = displayModel:FindFirstChild("Animate")
	if animateScript then
		local idleAnimation = animateScript:FindFirstChild("idle")
		if idleAnimation then
			local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
			animator.Parent = humanoid
			local animationTrack = animator:LoadAnimation(idleAnimation:FindFirstChildOfClass("Animation"))
			if animationTrack then
				animationTrack:Play()
			else
				warn("Falha ao carregar animação idle para " .. object.Name)
			end
		else
			warn("Animação idle não encontrada no script Animate para " .. object.Name)
		end
	else
		warn("Script Animate não encontrado em " .. object.Name)
	end
end

function DisplayModule._displayGear(object, itemType)
	-- Criar clone do personagem
	local characterClone = createCharacterClone("GearsDisplay")
	if not characterClone then
		return nil
	end

	-- Equipar o gear no personagem clonado
	local success = equipItemOnCharacter(characterClone, object, itemType)
	if not success then
		characterClone:Destroy()
		return nil
	end

	-- Setup de animação idle
	DisplayModule._setupIdleAnimation(characterClone)

	return characterClone
end

function DisplayModule._displayLamp(object, itemType)
	-- Criar clone do personagem
	local characterClone = createCharacterClone("LampsDisplay")
	if not characterClone then
		return nil
	end

	-- Equipar a lamp no personagem clonado
	local success = equipItemOnCharacter(characterClone, object, itemType)
	if not success then
		characterClone:Destroy()
		return nil
	end

	-- Setup de animação idle
	DisplayModule._setupIdleAnimation(characterClone)

	-- Setup dos labels
	setupNameAndRarityLabels("LampsDisplay", object)

	return characterClone
end

function DisplayModule._displayPose(object, itemType)
	-- Criar clone do personagem
	local characterClone = createCharacterClone("PosesDisplay")
	if not characterClone then
		return nil
	end

	-- Setup da animação específica da pose
	DisplayModule._setupPoseAnimation(characterClone, object)

	-- Setup dos labels
	setupNameAndRarityLabels("PosesDisplay", object)

	return characterClone
end

function DisplayModule._setupIdleAnimation(characterClone)
	local humanoid = characterClone:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		warn("Humanoid não encontrado no character clone")
		return
	end

	local animateScript = characterClone:FindFirstChild("Animate")
	if animateScript then
		local idleAnimation = animateScript:FindFirstChild("idle")
		if idleAnimation then
			local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
			animator.Parent = humanoid
			local animationTrack = animator:LoadAnimation(idleAnimation:FindFirstChildOfClass("Animation"))
			if animationTrack then
				animationTrack:Play()
			end
		end
	end
end

function DisplayModule._setupPoseAnimation(displayModel, object)
	local humanoid = displayModel:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		warn("Humanoid não encontrado em " .. displayModel.Name .. "! Verifique a estrutura do modelo.")
		displayModel:Destroy()
		return
	end

	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid

	local animStringValue = object:FindFirstChild("Animation")
	if animStringValue and animStringValue:IsA("StringValue") then
		local animId = animStringValue.Value

		if animId and animId ~= "" and tonumber(animId) then
			local animationObject = Instance.new("Animation")
			animationObject.AnimationId = "rbxassetid://" .. animId
			local animationTrack = animator:LoadAnimation(animationObject)
			if animationTrack then
				animationTrack:Play()
			else
				warn("Falha ao carregar animação para " .. object.Name)
			end
		else
			warn("Invalid animation ID in pose folder: " .. object.Name .. " - ID: " .. tostring(animId))
		end
	else
		warn("Animation StringValue not found in pose folder: " .. object.Name)
	end
end

-- ========================================================================
-- LIMPEZA
-- ========================================================================

function DisplayModule.clearDisplayDetails(clearModels, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, costumesFrame, currentSkinDisplayModel)
	if clearModels == nil or clearModels then
		if currentSkinDisplayModel then
			currentSkinDisplayModel:Destroy()
			currentSkinDisplayModel = nil
		end

		clearDisplay("WardrobeDisplay")
		clearDisplay("GearsDisplay")
		clearDisplay("AudiosDisplay")
		clearDisplay("LampsDisplay")
	end

	-- Ocultar frames de estatísticas
	statsSlashersFrame.Visible = false
	statsHeroesFrame.Visible = false
	statsGearsFrame.Visible = false
	costumesFrame.Visible = false

	-- Limpar labels dos displays
	clearNameAndRarityLabels("PosesDisplay")
	clearNameAndRarityLabels("LampsDisplay")
	clearNameAndRarityLabels("GearsDisplay")

	return currentSkinDisplayModel
end

return DisplayModule