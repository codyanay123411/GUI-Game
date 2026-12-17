--!strict
-- Project addon for installed Kohl's native Servers/ScrollerFast contracts.
-- No vendor source changes or new browser. Join goes through StaffServerService, because Kohl's own
-- join uses the instance ID, which Roblox refuses for matches.
return function(K)
	if not K.IsClient then return end
	local Players = game:GetService("Players")
	local metadata = game:GetService("ReplicatedStorage")
	local deadline = os.clock() + 30
	repeat task.wait() until (K.client and K.client.dashboard and K.client.dashboard.Servers and metadata:GetAttribute("_CurrentServerStudio") ~= nil) or os.clock() > deadline
	local browser = K.client and K.client.dashboard and K.client.dashboard.Servers
	if not browser or not browser.RenderItem or typeof(browser.RenderItem._value) ~= "function"
		or not browser._instance or typeof(browser.updateList) ~= "function" or not K.Data.servers then
		warn("[CurrentServer] Unsupported Kohl Servers handles; recheck addon compatibility.")
		return
	end
	if browser._instance:GetAttribute("CurrentServerMounted") then return end
	browser._instance:SetAttribute("CurrentServerMounted", true)
	local id = metadata:GetAttribute("_CurrentServerJobId")
	local studio = metadata:GetAttribute("_CurrentServerStudio") == true
	local usableId = typeof(id) == "string" and id ~= "" and not studio
	-- Presentation key only, never a fabricated Roblox ID or teleport destination.
	local key = if usableId then id else "__CurrentStudioSession"
	local startedAt = metadata:GetAttribute("_CurrentServerStartedAt") or os.time()
	local UI = K.UI
	local query, received = "", false
	local mountedAt=os.clock()
	for jobId in K.Data.servers do if jobId~=key then received=true;break end end
	local function height() return UI.Theme.FontSize()+UI.Theme.PaddingDouble().Offset end
	local header=UI.new "Frame"{Parent=browser._instance,Name="ServerSearch",LayoutOrder=-3,BackgroundTransparency=1,Size=function()return UDim2.new(1,0,0,height())end}
	local search=UI.new "Input"{Parent=header,Placeholder="Search full or partial JobId",ClearTextButton=true,Fill=true,Size=function()return UDim2.new(1,-height()-UI.Theme.Padding().Offset,1,0)end}
	local go=UI.new "Button"{Parent=header,Label="Go",Padding=UDim.new(),AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=function()return UDim2.fromOffset(height(),height())end}
	header:SetAttribute("BlocksMapInput",true)
	local status=UI.new "TextLabel"{Parent=browser._instance,Name="ServerSearchStatus",LayoutOrder=-2,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,TextWrapped=true,RichText=false,FontFace=UI.Theme.Font,TextSize=UI.Theme.FontSizeSmall,TextColor3=UI.Theme.PrimaryText,TextXAlignment=Enum.TextXAlignment.Left,Text="Loading active-server inventory…"}
	local function filter(self, list)
		local result={}
		for _,jobId in list do
			if query=="" or (jobId~=key or usableId) and string.find(string.lower(jobId),query,1,true) then table.insert(result,jobId) end
		end
		table.sort(result,function(a,b)
			local exactA,exactB=string.lower(a)==query,string.lower(b)==query
			if exactA~=exactB then return exactA end
			if (a==key)~=(b==key) then return a==key end
			return string.lower(a)<string.lower(b)
		end)
		local message=if #result==0 then "No active server matches." else tostring(#result).." active server"..(if #result==1 then "" else "s")..(if query~="" then " matched." else ".")
		if studio then message..=" Studio discovery unavailable; current Studio session has no live JobId."
		elseif not received then message..=if os.clock()-mountedAt<10 then " Loading remote discovery…" else " Discovery unavailable (no response); showing known inventory. Retry Go shortly." end
		status.Text=message
		return result
	end
	local function applySearch()
		query=string.lower(search._input.Text:match("^%s*(.-)%s*$")or "")
		browser._scroller.CanvasPosition=Vector2.zero
		status.Text="Searching authorized inventory…"
		browser:refreshList()
	end
	UI.edit(go,{Activated=applySearch})
	search._input.FocusLost:Connect(function(enter)if enter then applySearch()end end)
	search._input:GetPropertyChangedSignal("Text"):Connect(function()if search._input.Text=="" then applySearch()end end)
	-- Native Servers installs its initial filter with task.defer; mount ours afterwards.
	task.defer(function()browser:filter(filter)end)
	local notes: { [string]: string } = {} -- What each server is, from our own registry.
	local joining = false
	local function join(jobId)
		if joining or typeof(jobId) ~= "string" then return end
		joining = true
		status.Text = "Joining…"
		require(Players.LocalPlayer.PlayerScripts.Controllers.ModerationController).JoinServer(jobId, function(ok, result)
			joining = false
			status.Text = tostring(result.message or (if ok then "Joining…" else "Couldn't join. Try again."))
		end)
	end
	local original = browser.RenderItem._value
	browser.RenderItem(function(self, item, jobId)
		local current = jobId == key
		local place = item._instance.Place
		if not item._instance:GetAttribute("StaffJoin") then
			item._instance:SetAttribute("StaffJoin", true)
			for _, child in item._instance:GetChildren() do
				if child:IsA("GuiButton") then child.Activated:Connect(function() join(item._instance:GetAttribute("JoinId")) end) end
			end
			-- Kohl writes the place's name here, sometimes late. It is the same for every server.
			place:GetPropertyChangedSignal("Text"):Connect(function()
				local note = item._instance:GetAttribute("Note")
				if note and place.Text ~= note then place.Text = note end
			end)
		end
		item._instance:SetAttribute("JoinId", if current then nil else jobId)
		item._instance:SetAttribute("Note", if current then nil else notes[jobId])
		if current then
			item.lastRender = nil
			item.jobId, item.placeId = nil, nil -- native Activated cannot route this row
			item._instance.Id.Text = "Current server"
			item._instance.Place.Text = if studio then "Studio session" elseif not usableId then "No routable ID" elseif metadata:GetAttribute("InLobby") then "Lobby" else "Match"
			item._instance.Count.Text = tostring(#Players:GetPlayers())
			item._instance.Age.Text = K.Util.Time.clock(math.max(0, os.time() - startedAt))
			item._instance:SetAttribute("CurrentServer", true)
		else
			original(self, item, jobId)
			item.jobId, item.placeId = nil, nil -- Our Join replaces Kohl's.
			if notes[jobId] then place.Text = notes[jobId] end
			item._instance:SetAttribute("CurrentServer", false)
		end
		-- Native virtual rows can be recycled: restore other rows' normal Join state.
		-- Leave room for the full Already here label at compact dashboard widths.
		for _,child in item._instance:GetChildren()do
			if child:IsA("ImageLabel") or child.Name=="Spacer" then child.Visible=false end
		end
		for _, child in item._instance:GetDescendants() do
			if child:IsA("GuiButton") and child.Name ~= "JobIdCopy" then
				child.Size=UDim2.new(.25,0,1,-UI.Theme.Padding().Offset)
				child.Active = not current
				child.Selectable = not current
				child.Interactable = not current
			elseif child:IsA("TextLabel") and child.Name == "Label" then
				UI.edit(child,{TextWrapped=true,TextTruncate=Enum.TextTruncate.None,TextSize=UI.Theme.FontSizeSmall})
				child.Text = if current then "Already here" else "Join"
				child.TextTransparency = if current then .35 else 0
			end
		end

		local controller = require(Players.LocalPlayer.PlayerScripts.Controllers.ModerationController)
		local label = item._instance.Id
		local allowed = controller.CanRead()
		if allowed then
			label.AutomaticSize = Enum.AutomaticSize.None;label.Size = UDim2.new(.35,0,1,0);label.TextWrapped = true;label.TextSize = 11
			label.Text = (if current then "Current server · " elseif query~="" and string.lower(jobId)==query then "Exact match · " else "") .. (if current and not usableId then "Studio JobId unavailable" else "JobId: " .. jobId)
		end
		local copy = label:FindFirstChild("JobIdCopy")
		if not copy then
			copy = Instance.new("TextButton");copy.Name = "JobIdCopy";copy.Text = "";copy.BackgroundTransparency = 1;copy.Size = UDim2.fromScale(1,1);copy.Parent = label;copy:SetAttribute("BlocksMapInput",true)
			copy.Activated:Connect(function() if controller.CanRead() and copy:GetAttribute("ActualJobId") then controller.Copy("Server JobId",copy:GetAttribute("ActualJobId")) end end)
		end
		copy:SetAttribute("ActualJobId",if current and not usableId then nil else jobId)
		copy.Visible = allowed;copy.Active = allowed and not (current and not usableId);copy.Interactable = copy.Active
	end)
	local function refresh()
		local row = { game.PlaceId, #Players:GetPlayers(), startedAt }
		K.Data.servers[key] = row
		K.client.servers._value[key] = row
		local empty = browser._instance:FindFirstChild("EmptyListLabel", true)
		if empty and empty:IsA("GuiObject") then empty.Visible = false end
		browser:updateList()
	end
	local stateConnection = K.client.servers:Connect(refresh)
	local discoveryConnection=K.Remote.Servers:Connect(function()received=true;task.defer(refresh)end)
	local added = Players.PlayerAdded:Connect(function() task.defer(refresh) end)
	local removed = Players.PlayerRemoving:Connect(function() task.defer(refresh) end)
	local alive = true
	browser._instance.Destroying:Connect(function()
		alive = false
		added:Disconnect();removed:Disconnect()
		if discoveryConnection and typeof(discoveryConnection.Disconnect)=="function" then discoveryConnection:Disconnect() end
		if stateConnection and typeof(stateConnection.Disconnect) == "function" then stateConnection:Disconnect() end
	end)
	refresh()
	local function learn()
		require(Players.LocalPlayer.PlayerScripts.Controllers.ModerationController).Servers(function(ok, result)
			if not ok or not result.ok or not alive then return end
			table.clear(notes)
			for _, row in result.rows do notes[row.id] = row.note end
			browser:refreshList()
		end)
	end
	browser._instance:GetPropertyChangedSignal("Visible"):Connect(function() if browser._instance.Visible then learn() end end)
	task.spawn(function()
		-- The native component may mount after this addon: initial nil Parent is not destruction.
		while alive do
			task.wait(15)
			if not alive then break end
			if browser._instance.Visible then
				refresh()
				learn()
			end
		end
	end)
	print("[CurrentServer] Extended native Kohl Servers list.")
end
