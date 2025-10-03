-- ========================================================================
-- CostumesModule.lua
-- Módulo para gerenciar costumes dos itens
-- ========================================================================

-- Serviços
local inventoryGui = script.Parent
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

-- Importar módulos
local ConfigModule = require(script.Parent.ConfigModule)
local DisplayModule = require(script.Parent.DisplayModule)
local StatsModule = require(script.Parent.StatsModule)

-- Modelos
local inventoryModel = Workspace:WaitForChild("Inventory")
local interface2 = inventoryModel:WaitForChild("Interface2")

-- Referências da UI
local description = interface2:WaitForChild("SurfaceGui"):WaitForChild("Description")
local stats = interface2:WaitForChild("SurfaceGui"):WaitForChild("Stats")
local infoLabel = interface2:WaitForChild("SurfaceGui"):WaitForChild("Info")

local CostumesModule = {}
local player = Players.LocalPlayer

function CostumesModule.displayCostumes(itemFolder, itemType, costumesFrame, costumesTemplate, equipSound, errorSound, currentSelectedItems, currentItemTypes, currentSkinDisplayModel, statsSlashersFrame, statsHeroesFrame, statsGearsFrame, slashersFrame, heroesFrame, gearsFrame)
	-- Limpar costumes existentes
	for _, child in pairs(costumesFrame.Folder:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	local costumesFolder = itemFolder:FindFirstChild("Costumes")
	if not costumesFolder then
		warn("Pasta Costumes não encontrada para o item: " .. itemFolder.Name)
		return currentSkinDisplayModel, currentSelectedItems, currentItemTypes
	end

	-- Obter o inventário correto baseado no tipo de item
	local inventoryFolder
	if itemType == "slasher" then
		inventoryFolder = player:FindFirstChild("SlasherInventory")
	elseif itemType == "hero" then
		inventoryFolder = player:FindFirstChild("HeroInventory")
	elseif itemType == "gear" then
		inventoryFolder = player:FindFirstChild("GearInventory")
	end

	if not inventoryFolder then
		warn("Inventário não encontrado para o tipo: " .. itemType)
		costumesFrame.Visible = false
		return currentSkinDisplayModel, currentSelectedItems, currentItemTypes
	end

	-- Verificar quais costumes o jogador possui
	local validCostumes = {}
	for _, costume in pairs(costumesFolder:GetChildren()) do
		if costume:IsA("Model") or costume:IsA("Folder") then
			-- Verificar se o jogador possui este costume no inventário
			if inventoryFolder:FindFirstChild(costume.Name) then
				table.insert(validCostumes, costume)
			end
		end
	end

	if #validCostumes == 0 then
		costumesFrame.Visible = false
		return currentSkinDisplayModel, currentSelectedItems, currentItemTypes
	end

	costumesFrame.Visible = true

	for _, costume in pairs(validCostumes) do
		local frame = costumesTemplate:Clone()
		frame.Name = costume.Name

		local title = frame:FindFirstChild("Title")
		if title then
			title.Text = costume.Name
		end

		-- Verificar se está equipado
		local equippedValue
		if itemType == "slasher" then
			equippedValue = player.EquippedSlasher.Value
		elseif itemType == "hero" then
			equippedValue = player.EquippedHero.Value
		elseif itemType == "gear" then
			equippedValue = player.EquippedGear.Value
		end

		local isEquipped = equippedValue == costume.Name
		if isEquipped then
			title.TextColor3 = Color3.fromRGB(0, 255, 0)
			frame.BackgroundColor3 = Color3.fromRGB(40, 207, 31)
		else
			title.TextColor3 = Color3.fromRGB(255, 255, 255)
			frame.BackgroundColor3 = Color3.fromRGB(207, 207, 207)
		end

		frame.Visible = true
		frame.Parent = costumesFrame.Folder

		local previewButton = frame:WaitForChild("Preview")
		previewButton.MouseButton1Click:Connect(function()
			local result = game.ReplicatedStorage.Events.Server.BuyItem:InvokeServer(costume.Name, itemType, itemType, itemFolder.Name)
			if result == "equipped" then
				-- Atualizar visual dos costumes
				for _, otherFrame in pairs(costumesFrame.Folder:GetChildren()) do
					if otherFrame:IsA("Frame") then
						local otherTitle = otherFrame:FindFirstChild("Title")
						if otherFrame.Name == costume.Name then
							otherTitle.TextColor3 = Color3.fromRGB(0, 255, 0)
							otherFrame.BackgroundColor3 = Color3.fromRGB(40, 207, 31)
						else
							otherTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
							otherFrame.BackgroundColor3 = Color3.fromRGB(207, 207, 207)
						end
					end
				end

				-- Atualizar frames principais
				local parentFrame
				if itemType == "slasher" then
					parentFrame = slashersFrame
				elseif itemType == "hero" then
					parentFrame = heroesFrame
				elseif itemType == "gear" then
					parentFrame = gearsFrame
				end

				for _, frame in pairs(parentFrame.Folder:GetChildren()) do
					if frame:IsA("Frame") then
						local title = frame:FindFirstChild("Title")
						if frame.Name == "DEFAULT" then
							local settingsFolder = itemFolder:FindFirstChild("SettingsItem")
							local displayName = itemFolder.Name
							if settingsFolder then
								local nameAttribute = settingsFolder:GetAttribute("Name")
								if nameAttribute then
									displayName = nameAttribute
								end
							end
							if title.Text == displayName then
								title.TextColor3 = Color3.fromRGB(0, 255, 0)
								frame.BackgroundColor3 = Color3.fromRGB(40, 207, 31)
							end
						else
							if frame.Name ~= itemFolder.Name then
								title.TextColor3 = Color3.fromRGB(255, 255, 255)
								frame.BackgroundColor3 = Color3.fromRGB(207, 207, 207)
							end
						end
					end
				end

				if equipSound then
					equipSound:Play()
				end

				DisplayModule.playSandEffect()

				currentSelectedItems[itemType] = costume.Name
				currentItemTypes[itemType] = itemType
			elseif result == "failed" then
				if errorSound then
					errorSound:Play()
				end
			end

			-- Limpar displays existentes antes de mostrar o novo costume
			if currentSkinDisplayModel then
				currentSkinDisplayModel:Destroy()
				currentSkinDisplayModel = nil
			end

			-- Limpar todos os displays para evitar conflitos visuais
			local function clearAllDisplays()
				local displays = {"WardrobeDisplay", "GearsDisplay", "LampsDisplay", "AudiosDisplay"}
				for _, displayName in pairs(displays) do
					local display = game.Workspace.Inventory:FindFirstChild(displayName)
					if display then
						for _, child in pairs(display:GetChildren()) do
							if child ~= display and not child:IsA("Folder") then
								child:Destroy()
							end
						end
					end
				end
			end

			clearAllDisplays()
			game:GetService("RunService").Heartbeat:Wait()

			currentSkinDisplayModel = DisplayModule.displayInWardrobe(costume, itemType, currentSkinDisplayModel)

			-- Atualizar infoLabel.Text e variáveis de seleção para consistência ao alternar
			local infoText = ConfigModule.getSetting(costume, "Info", "No description available")
			infoLabel.Text = infoText
			_G.CurrentSelectedObject = costume
			_G.CurrentItemType = itemType

			-- Esconder tudo primeiro
			description.Visible = false
			infoLabel.Visible = false
			stats.Visible = false
			statsSlashersFrame.Visible = false
			statsHeroesFrame.Visible = false
			statsGearsFrame.Visible = false

			-- Sempre mostrar Stats ao trocar de costume (já que é slasher/hero/gear)
			if _G.InventoryShowingStats then
				-- Se estava mostrando stats, continua mostrando
				StatsModule.displayStats(costume, itemType, statsSlashersFrame, statsHeroesFrame, statsGearsFrame)
				stats.Visible = true
			else
				-- Se estava mostrando description, continua mostrando description
				description.Visible = true
				infoLabel.Visible = true
			end

			DisplayModule.playItemSound(costume, itemType)
		end)
	end

	return currentSkinDisplayModel, currentSelectedItems, currentItemTypes
end

return CostumesModule