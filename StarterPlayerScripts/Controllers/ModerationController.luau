--!strict
-- Native Kohl presentation; moderation identities/records remain server-authoritative.
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Pagination = require(game.ReplicatedStorage.Shared.Util.ModerationPagination)
local SharedTheme = require(game.ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Device = require(script.Parent.DeviceController)
local Controller = {}
local K: any
local UI: any
local attached = false
local permissions: any = { submit = false, read = false, issue = false }
local pending, queue, staffTabs, settingRows, privateWindows = {}, {}, {}, {}, {}
local pumping = false
local report, warning, directory, log, copyWindow, historyWindow, detailWindow, noticeWindow: any
local showReport, history, reportDetail, applyPermissions: any
local removalWindow: any

local function request(action, payload, callback)
	if #queue >= 16 then task.defer(callback,false,{message="Too many pending requests. Retry shortly."});return end
	local entry = { id = Http:GenerateGUID(false), action = action, payload = payload or {}, callback = callback, done = false }
	table.insert(queue, entry)
	if pumping then return end
	pumping = true
	task.spawn(function()
		while #queue > 0 do
			local item = table.remove(queue, 1)
			pending[item.id] = item
			K.Remote.StrategyModeration:Fire(item.id,item.action,item.payload)
			local untilTime = os.clock() + 20
			repeat task.wait(.05) until item.done or os.clock() >= untilTime
			if not item.done then
				pending[item.id] = nil
				item.callback(false,{ message = "No confirmation received. Retry the unchanged submission; do not assume it was saved." })
			end
			task.wait(.3)
		end
		pumping = false
	end)
end
local function height() return UI.Theme.FontSize() + UI.Theme.PaddingDouble().Offset end
-- The small square buttons.
local function square() return if Device.IsPhone() then height() else height()-4 end
local function raw(value) return if typeof(value) == "table" then value._instance else value end
local function clear(parent)
	for _, child in parent:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
end
local function text(parent, value, small)
	return UI.new "TextLabel" {
		Parent = parent, BackgroundTransparency = 1, Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = UI.Theme.Font, TextSize = if small then UI.Theme.FontSizeSmall else UI.Theme.FontSize,
		TextColor3 = UI.Theme.PrimaryText, TextStrokeColor3 = UI.Theme.Primary, TextStrokeTransparency = UI.Theme.TextStrokeTransparency,
		RichText = false, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = value,
	}
end
local function active(button, enabled)
	button._instance.Active = enabled
	button._instance.Interactable = enabled
	button._content.Label.TextTransparency = if enabled then 0 else .5
end
local function button(parent, label, callback, enabled, properties)
	local result
	local options = { Parent = parent, Label = label, LabelProperties = { RichText = false },
		Activated = function() if result._instance.Active then callback() end end }
	for key, value in properties or {} do options[key] = value end
	result = UI.new "Button"(options)
	result._instance:SetAttribute("BlocksMapInput",true)
	-- Kohl keeps the last hovered state; a destroyed one breaks every later hover.
	result._instance.Destroying:Once(function()
		if UI._activeState.hover == result._hovering then UI._activeState.hover = nil end
	end)
	active(result,enabled ~= false)
	return result
end
local function input(parent, placeholder)
	local result = UI.new "Input" { Parent = parent, Placeholder = placeholder, ClearTextButton = true, Fill = true,
		Size = function() return UDim2.new(1,0,0,height()) end }
	result._instance:SetAttribute("BlocksMapInput",true)
	return result
end
local function scroll(parent)
	local result = UI.new "Scroller" { Parent = parent }
	result._instance:SetAttribute("BlocksMapInput",true)
	return result._instance
end
local function window(title, compact)
	local screen = workspace.CurrentCamera.ViewportSize
	local size = Vector2.new(math.min(if compact then 460 else 600,math.max(280,screen.X-24)),math.min(if compact then 310 else 500,math.max(230,screen.Y-60)))
	local native = UI.new "Window" { Parent = UI.LayerTopInset, Title = title, Visible = true,
		Size = UDim2.fromOffset(size.X,size.Y), Position = UDim2.new(.5,-size.X/2,.5,-size.Y/2) }
	native._instance:SetAttribute("BlocksMapInput",true)
	return { native = native, content = scroll(native._content) }
end
local function sensitive(view)
	privateWindows[view] = true
	view.native._instance.Destroying:Once(function() privateWindows[view] = nil end)
end
function Controller.Copy(label, value)
	if not K then return end
	if copyWindow then copyWindow.native._instance:Destroy() end
	copyWindow = window(label,true)
	text(copyWindow.content,"Select the exact ID and press Ctrl+C or your device's Copy action. The game does not write the clipboard.",true)
	local field = input(copyWindow.content,label)
	field.Value(value)
	field._input.Name = "ModerationCopyValue"
	field._input:GetPropertyChangedSignal("Text"):Connect(function() if field._input.Text ~= value then field.Value(value) end end)
	field._input:CaptureFocus();field._input.CursorPosition = #value+1;field._input.SelectionStart = 1
	button(copyWindow.content,"Close",function() copyWindow.native._instance.Visible = false end)
end
local shownTip: any
local function onScreen(instance: any): boolean
	if not instance:IsDescendantOf(game) then return false end
	local node = instance
	while node do
		if node:IsA("GuiObject") and not node.Visible then return false end
		if node:IsA("LayerCollector") then return node.Enabled end
		node = node.Parent
	end
	return false
end
-- Kohl shares one label between all tooltips. A control destroyed or hidden under the
-- pointer never receives InputEnded, so watch the shown control and release the label.
local function tooltip(native, value)
	local tip = UI.new "Tooltip" { Parent = native, Text = value, Hovering = native._hovering }
	tip.Visible:Connect(function(visible)
		if not visible then
			if shownTip == tip then shownTip = nil end
			return
		end
		if not onScreen(native._instance) then return end
		shownTip = tip
		task.spawn(function()
			while shownTip == tip and onScreen(native._instance) do task.wait(.1) end
			if shownTip ~= tip then return end
			shownTip = nil
			if native._instance:IsDescendantOf(game) then
				UI.deactivateState(native._hovering, "hover")
			else
				local label = UI.LayerTop:FindFirstChild("Tooltip")
				if label then label.Visible = false end
			end
		end)
	end)
end
local function row(parent, person, mode, selectTarget, selected)
	local selecting = mode == "Target"
	local base = UI.new "Frame" { Parent = parent, Name = (if selecting then "ReportTarget_" else "ModerationPlayer_")..person.userId,
		BackgroundTransparency = 1, AutomaticSize = if selecting then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
		Size = function() return UDim2.new(1,0,0,height()) end }
	UI.new "UISizeConstraint" { Parent = base, MinSize = function() return Vector2.new(if selecting then UI.Theme.FontSize()*28 else 0,0) end }
	UI.new "UIListLayout" { Parent = base, FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UI.Theme.Padding, Wraps = not selecting }
	local avatar = UI.new "ImageLabel" { Parent = base, LayoutOrder = 1, BackgroundColor3 = UI.Theme.PrimaryText,
		BackgroundTransparency = UI.Theme.TransparencyHeavy, Size = function() return UDim2.fromOffset(height()-4,height()-4) end,
		Image = "rbxthumb://type=AvatarHeadShot&id="..person.userId.."&w=48&h=48" }
	UI.new "UICorner" { Parent = avatar, CornerRadius = UI.Theme.CornerPadded }
	local name = button(base,person.username,function() if selecting then selectTarget(person) else history(person.userId,person.username) end end,true,{BackgroundTransparency=1,Padding=UDim.new(),TextXAlignment=Enum.TextXAlignment.Left})
	UI.edit(name,{ LayoutOrder = 2, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Padding = UDim.new(),
		Size = function() return UDim2.new(1,-(height()*2 + UI.Theme.FontSize()*11 + UI.Theme.Padding().Offset*4),0,height()) end })
	if not selecting then UI.new "UISizeConstraint" {Parent=name._instance,MinSize=function()return Vector2.new(UI.Theme.FontSize()*6,0)end} end
	UI.edit(name._content.Label,{ FontFace = UI.Theme.FontBold, TextColor3 = if (person.warningCount or 0)>0 then function() return UI.Theme.Invalid():Lerp(SharedTheme.Colors.dangerText,.45) end else UI.Theme.PrimaryText })
	tooltip(name,person.username.." · "..person.displayName..(if Players:GetPlayerByUserId(person.userId) then " · In this server" else " · Recorded player"))
	local id = button(base,"["..person.userId.."]",function() Controller.Copy("UserId",tostring(person.userId)) end,true,{BackgroundTransparency=1,Padding=UDim.new()})
	UI.edit(id,{ LayoutOrder = 3, BackgroundTransparency = 1, Padding = UDim.new(), Size = function() return UDim2.new(0,UI.Theme.FontSize()*7,0,height()) end, TextSize = UI.Theme.FontSizeSmall })
	tooltip(id,"Copy UserId "..person.userId)
	local count = UI.new "TextLabel" { Parent = base, LayoutOrder = 4, BackgroundTransparency = 1,
		Size = function() return UDim2.new(0,UI.Theme.FontSize()*4,0,height()) end,
		Text = if selecting then (if selected == person.userId then "Selected ✓" else "Select") else "Warn "..tostring(person.warningCount or "–"),
		FontFace = UI.Theme.Font, TextSize = UI.Theme.FontSizeSmall, TextColor3 = UI.Theme.PrimaryText, RichText = false, TextTruncate = Enum.TextTruncate.AtEnd }
	if selecting then
		local choose = button(base,if selected == person.userId then "✓" else "+",function() selectTarget(person) end)
		UI.edit(choose,{LayoutOrder = 5, Size = function() return UDim2.fromOffset(square(),square()) end})
		if selected == person.userId then UI.edit(base,{ BackgroundColor3 = UI.Theme.Secondary, BackgroundTransparency = UI.Theme.TransparencyHeavy }) end
	else
		local add = button(base,"+",function()
			if warning then warning.native._instance:Destroy() end
			warning = Controller.Warning(person)
		end,permissions.issue)
		UI.edit(add,{ LayoutOrder = 5, Size = function() return UDim2.fromOffset(square(),square()) end })
		tooltip(add,"Add warning — not a role")
	end
	return base
end
-- "This server" and "All players" buttons. This server is chosen first.
local function scopeTabs(parent, name, order, onChoose)
	local scopes=UI.new "Frame"{Parent=parent,Name=name,LayoutOrder=order,BackgroundTransparency=1,Size=function()return UDim2.new(1,0,0,height())end}
	UI.new "UIListLayout"{Parent=scopes,FillDirection=Enum.FillDirection.Horizontal,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UI.Theme.Padding,HorizontalFlex=Enum.UIFlexAlignment.Fill}
	local scope,choices,shownScope="Server",{},UI.state("Server")
	local function show(value)
		scope=value;shownScope(value)
		for key,choice in choices do
			choice.Label((if key==value then"✓ "else"")..(if key=="Server"then"This server"else"All players"))
		end
	end
	for index,key in{"Server","All"}do
		local choice=button(scopes,"",function()if scope~=key then show(key);onChoose(key)end end,true,{Padding=UDim.new(),
			-- Own value: the default is Kohl's shared theme state, so setting it restyles every control.
			BackgroundTransparency=function()return if shownScope()==key then .6 else .9 end,
			HoverTransparency=function()return if shownScope()==key then .55 else .75 end})
		choice._instance.Name=name.."_"..key;choice._instance.LayoutOrder=index
		UI.edit(choice,{Size=function()return UDim2.new(.5,0,0,height())end});choices[key]=choice
	end
	show("Server")
end
local function listPanel(parent, placeholder)
	local frame = UI.new "Frame" { Parent = parent, BackgroundTransparency=1,Size=UDim2.fromScale(1,1) }
	UI.new "UIListLayout" { Parent=frame,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UI.Theme.Padding }
	local header=UI.new "Frame" {Parent=frame,LayoutOrder=1,BackgroundTransparency=1,Size=function()return UDim2.new(1,0,0,height())end}
	local search=input(header,placeholder)
	UI.edit(search,{ Size=function()return UDim2.new(1,-height()-UI.Theme.Padding().Offset,1,0)end })
	local refresh=button(header,"Go",function()end,true,{Padding=UDim.new()})
	UI.edit(refresh,{ AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=function()return UDim2.fromOffset(height(),height())end })
	local status=text(frame,"Loading…",true);status.LayoutOrder=2
	local items=scroll(frame);items.Name="ModerationRows";items.LayoutOrder=3
	items.AutomaticCanvasSize=Enum.AutomaticSize.XY;items.ScrollingDirection=Enum.ScrollingDirection.XY
	UI.new "UIFlexItem" {Parent=items,FlexMode=Enum.UIFlexMode.Fill}
	return {root=frame,header=header,search=search,status=status,rows=items,refresh=refresh,epoch=0}
end
local function detail(parent,event)
	text(parent,event.reason)
	text(parent,"Target: "..event.target.username.." · "..event.target.userId,true)
	text(parent,"Reporter / staff: "..event.author.username.." · "..event.author.userId,true)
	text(parent,"UTC: "..DateTime.fromUnixTimestamp(event.at):ToIsoDate().."\nEvent: "..event.id,true)
	button(parent,"UserId: "..event.target.userId,function()Controller.Copy("UserId",tostring(event.target.userId))end)
	text(parent,"Submission PlaceId: "..event.placeId,true)
	button(parent,if event.jobId=="" then "Submission Studio session · JobId unavailable" else "Submission JobId: "..event.jobId,function()Controller.Copy("Submission server JobId",event.jobId)end,event.jobId~="")
end
reportDetail=function(event)
	if detailWindow then detailWindow.native._instance:Destroy() end
	detailWindow=window("Report · "..event.target.username);sensitive(detailWindow)
	if permissions.verification then text(detailWindow.content,"SYNTHETIC — mock storage/filtering",true) end
	detail(detailWindow.content,event)
end
local function confirmReportRemoval(event, reload)
	if removalWindow then removalWindow.native._instance:Destroy() end
	local view=window("Remove report",true);removalWindow=view;sensitive(view)
	text(view.content,"Remove report about "..event.target.username.." ["..event.target.userId.."]?")
	text(view.content,DateTime.fromUnixTimestamp(event.at):ToIsoDate().." · Report ["..event.id.."]",true)
	text(view.content,"Original and removal remain in staff audit. Warnings and the player directory are unchanged.",true)
	local feedback=text(view.content,"",true)
	local remove, cancel
	remove=button(view.content,"Remove report",function()
		active(remove,false);active(cancel,false);remove.Label("Removing…")
		request("RemoveReport",{reportId=event.id,ticket=event.removalToken},function(ok,result)
			if not feedback.Parent then return end
			feedback.Text=result.message
			if ok then remove.Label("Removed");cancel.Label("Close");reload()
			else remove.Label("Retry removal");active(remove,permissions.removeReport==true) end
			active(cancel,true)
		end)
	end,permissions.removeReport==true and event.removalToken~=nil)
	cancel=button(view.content,"Cancel",function()view.native._instance:Destroy()end)
end
history=function(userId,name)
	if historyWindow then historyWindow.native._instance:Destroy() end
	local view=window(name.." · Warning history");historyWindow=view;sensitive(view);view.target=userId
	local status=text(view.content,"Loading…",true)
	local feedback=text(view.content,"",true)
	local entries=UI.new "Frame"{Parent=view.content,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y}
	UI.new "UIListLayout"{Parent=entries,Padding=UI.Theme.Padding,SortOrder=Enum.SortOrder.LayoutOrder}
	local epoch=0
	local load: any
	load=function(page)
		epoch+=1;local version=epoch
		if page==0 then clear(entries)end
		status.Text="Loading warning history…"
		request("History",{target=userId,page=page},function(ok,result)
			if version~=epoch or not permissions.read or not status.Parent then return end
			if not ok then status.Text=result.message;local retry;retry=button(entries,"Retry history",function()retry._instance:Destroy();load(page)end);return end
			status.Text=(if permissions.verification then"SYNTHETIC · "else"")..(if result.total==0 then"No warnings"else"Warnings: "..result.total.." · oldest first")
			if #result.rows==0 and result.total>0 then text(entries,"No active warnings on this page.",true)end
			for _,event in result.rows do
				local group=UI.new "Frame"{Parent=entries,Name="Warning_"..event.id,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y}
				UI.new "UIListLayout"{Parent=group,Padding=UI.Theme.Padding,SortOrder=Enum.SortOrder.LayoutOrder}
				local header=UI.new "Frame"{Parent=group,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y}
				UI.new "UIListLayout"{Parent=header,SortOrder=Enum.SortOrder.LayoutOrder,FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Top,Padding=UI.Theme.Padding,Wraps=true}
				local width=function()return UI.Theme.FontSize()*5+UI.Theme.PaddingDouble().Offset end
				local stamp=text(header,"Warn "..event.sequence.." · "..DateTime.fromUnixTimestamp(event.at):ToIsoDate())
				stamp.LayoutOrder=1
				UI.edit(stamp,{Size=function()return UDim2.new(1,-width()-UI.Theme.Padding().Offset,0,height())end})
				local remove
				remove=button(header,"Remove",function()
					active(remove,false);remove.Label("Removing…");feedback.Text="Removing this warning…"
					request("RemoveWarn",{target=userId,warningId=event.id,ticket=event.removalToken},function(saved,result)
						if not feedback.Parent then return end
						feedback.Text=result.message
						if saved then load(0);if directory and directory.page.Visible then directory.load(nil)end
						else remove.Label("Retry");active(remove,permissions.remove==true)end
					end)
				end,permissions.remove==true and event.removalToken~=nil)
				UI.edit(remove,{LayoutOrder=2,Size=function()return UDim2.fromOffset(width(),height())end})
				tooltip(remove,if permissions.remove then"Remove this exact warning; preserve its staff audit."else"RemoveWarn permission required.")
				detail(group,event)
			end
			if result.nextPage then local nextButton;nextButton=button(entries,"Next warnings",function()nextButton._instance:Destroy();load(result.nextPage)end)end
		end)
	end
	view.reload=function()if view.native._instance.Parent then load(0)end end
	load(0)
end
local UP=44
local function newForm(title,kind,person)
	local view=window(title,kind=="Warning")
	local form={native=view.native,content=view.content,selected=person,pending=false,saved=false}
	form.caption=text(view.content,if permissions.verification then "SYNTHETIC — mock storage/filtering" else "No automatic warning, ban or punishment.",true)
	form.status=text(view.content,"",true)
	local reason=input(view.content,"Reason · 10–500 characters");reason._input.Name="ModerationReason";form.reason=reason._input
	-- On a phone the keyboard takes the lower half: the reason and Submit stand in one row, and while you type
	-- everything above them steps aside.
	local phone=Device.IsPhone()
	local line: any = nil
	if phone then
		line=UI.new "Frame"{Parent=view.content,Name="ReasonRow",BackgroundTransparency=1,Size=function()return UDim2.new(1,0,0,height())end}
		reason._instance.Parent=line
		UI.edit(reason,{Size=function()return UDim2.new(1,-UI.Theme.FontSize()*6-UI.Theme.Padding().Offset,0,height())end})
		local put, size = view.native._instance.Position, view.native._instance.Size
		reason._input.Focused:Connect(function()
			local aside={}
			for _,item in view.content:GetChildren()do if item:IsA("GuiObject")and item~=line and item.Visible then item.Visible=false;table.insert(aside,item)end end
			local window=view.native._instance
			while reason._input:IsFocused()and window.Parent do
				local top=Device.KeyboardTop()
				local room=if top<math.huge then top else size.Y.Offset
				-- Into the strip beside Roblox's own buttons.
				window.Position=UDim2.new(put.X.Scale,put.X.Offset,0,-UP)
				window.Size=UDim2.fromOffset(size.X.Offset,math.clamp(room+UP-4,height()*2+30,size.Y.Offset+UP))
				task.wait(.1)
			end
			window.Position=put;window.Size=size
			for _,item in aside do if item.Parent then item.Visible=true end end
		end)
	end
	local submit
	local function update()
		local value=form.reason.Text:match("^%s*(.-)%s*$")or"";local length=utf8.len(value)
		local valid=length and length>=10 and length<=500 and #value<=2000 and not value:find("[%z\1-\8\11\12\14-\31]")
		local allowed=if kind=="Report"then permissions.submit else permissions.issue
		if not allowed and not form.pending and not form.saved then form.status.Text=if permissions.message and permissions.message~="" then permissions.message else "Moderation permission required." end
		active(submit,allowed and not form.pending and not form.saved and form.selected~=nil and (form.ticket~=nil or valid==true))
	end
	form.update=update
	local function finish(ok,result)
		if not form.status.Parent then return end
		form.pending=false;form.saved=ok
		form.status.Text=result.message or (if ok then "Saved."else"Could not confirm save. Retry the unchanged submission.")
		form.reason.TextEditable=not form.ticket and not ok
		if ok then form.ticket=nil;submit.Label("Saved");if kind=="Warning"and directory and directory.page.Visible then directory.load(nil)end end
		update()
	end
	local function commit() request(if kind=="Report"then"SubmitReport"else"Warn",{ticket=form.ticket},finish)end
	submit=button(if phone then line else view.content,"Submit",function()
		if form.pending or form.saved or not form.selected then return end
		form.pending=true;form.reason.TextEditable=false;form.status.Text="Submitting…";update()
		if form.ticket then commit();return end
		request("Prepare",{kind=kind,target=form.selected.userId,reason=form.reason.Text},function(ok,result)
			if not form.status.Parent then return end
			if not ok then finish(false,result);return end
			form.ticket=result.ticket;commit()
		end)
	end,false)
	submit._instance.Name="ModerationSubmit";form.submit=submit
	if phone then UI.edit(submit,{AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=function()return UDim2.fromOffset(UI.Theme.FontSize()*6,height())end,Padding=UDim.new()})end
	button(view.content,"Cancel",function()view.native._instance.Visible=false end)
	form.reason:GetPropertyChangedSignal("Text"):Connect(update)
	update()
	return form
end
function Controller.Warning(person)
	local form=newForm("Warning · "..person.username,"Warning",person);sensitive(form)
	return form
end
showReport=function()
	if report and (report.pending or report.ticket)then report.native._instance.Visible=true;return end
	if report then report.native._instance:Destroy()end
	local form=newForm("Report a player","Report",nil);report=form
	form.native._instance.Name="StrategyReportWindow"
	local holder=UI.new "Frame"{Parent=form.content,LayoutOrder=-1,BackgroundTransparency=1,Size=function()return UDim2.new(1,0,0,height()*(if Device.IsPhone()then 4.6 else 8))end}
	local list=listPanel(holder,"Search a name or UserId")
	local scope, searched, allStatus = "Server",nil,"Includes players who left."
	local selectedLabel=text(form.content,"Pick a player to report.",true);selectedLabel.LayoutOrder=-1
	local known, nextCursor, epoch, busyLookup = {},nil,0,false
	local render: any
	local function selectTarget(person)
		if form.pending or form.ticket or form.saved then return end
		form.selected=person;known[person.userId]=person
		selectedLabel.Text="Selected: "..person.username.." ["..person.userId.."]"..(if Players:GetPlayerByUserId(person.userId)then" · In server"else" · Recorded / left server")
		form.update();render()
	end
	render=function()
		if not list.rows.Parent then return end
		clear(list.rows)
		local query=string.lower(list.search._input.Text:match("^%s*(.-)%s*$")or"")
		for _,p in Players:GetPlayers()do known[p.UserId]={userId=p.UserId,username=p.Name,displayName=p.DisplayName}end
		local rows={}
		for _,person in known do
			if scope=="Server"and not Players:GetPlayerByUserId(person.userId)then continue end
			if query==""or tostring(person.userId)==query or string.find(string.lower(person.username),query,1,true)or string.find(string.lower(person.displayName),query,1,true)then table.insert(rows,person)end
		end
		table.sort(rows,function(a,b)local ac,bc=Players:GetPlayerByUserId(a.userId)~=nil,Players:GetPlayerByUserId(b.userId)~=nil;if ac~=bc then return ac end;return a.username<b.username end)
		for i,person in rows do if i>200 then break end;row(list.rows,person,"Target",selectTarget,form.selected and form.selected.userId)end

		if scope=="All"and nextCursor then local more;more=button(list.rows,"Next recorded players",function()more._instance:Destroy();form.lookup(nextCursor)end);more._instance.LayoutOrder=1000 end
		if form.selected then selectedLabel.Text="Selected: "..form.selected.username.." ["..form.selected.userId.."]"..(if Players:GetPlayerByUserId(form.selected.userId)then" · In server"else" · Recorded / left server")end
		list.status.Text=if scope=="Server"then(if #rows==0 then"No match here. Try All players."else"Someone left? Use All players.")
			elseif #rows==0 and searched and allStatus=="Includes players who left."then"No players found."else allStatus
	end
	form.lookup=function(cursor)
		epoch+=1;local version=epoch;busyLookup=true;allStatus="Searching…";list.status.Text=allStatus
		request("ReportTargets",{query=list.search._input.Text,cursor=cursor},function(ok,result)
			if not holder.Parent or version~=epoch then return end
			busyLookup=false
			if ok then known=if form.selected then{[form.selected.userId]=form.selected}else{};for _,person in result.rows do known[person.userId]=person end;nextCursor=result.next;searched=true end
			allStatus=if ok then result.warning or "Includes players who left."else result.message.." You can still pick players in this server."
			render()
		end)
	end
	-- This server is answered from the live player list; only All players asks the server.
	list.header.LayoutOrder=0
	scopeTabs(list.root,"ReportScope",1,function(value)
		scope=value
		if scope=="All"and not searched and not busyLookup then form.lookup(nil)else render()end
	end)
	UI.edit(list.refresh,{Activated=function()if scope=="All"then form.lookup(nil)else render()end end});tooltip(list.refresh,"Search")
	list.search._input:GetPropertyChangedSignal("Text"):Connect(function()
		epoch+=1;nextCursor=nil;searched=nil;busyLookup=false;known=if form.selected then{[form.selected.userId]=form.selected}else{}
		if scope=="All"then allStatus="Searching…"end
		render();local version=epoch
		task.delay(.5,function()if holder.Parent and version==epoch and scope=="All"then form.lookup(nil)end end)
	end)
	local a=Players.PlayerAdded:Connect(function()render()end)
	local b=Players.PlayerRemoving:Connect(function(p)known[p.UserId]={userId=p.UserId,username=p.Name,displayName=p.DisplayName};task.defer(render)end)
	form.native._instance.Destroying:Once(function()a:Disconnect();b:Disconnect()end)
	render()
end
function Controller.Open()
	if not K then return end
	request("Open",{},function(ok,result)if not ok then showReport();report.status.Text=result.message end end)
end
local function staffPage(name)
	local tabs=K.client.dashboard.Tabs
	local page=UI.new "Frame"{Name=name,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Visible=false}
	local container=UI.new "Frame"{Name=name,Parent=tabs._pages.Parent,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),LayoutOrder=if name=="Players"then 35 else 55}
	tabs._pageCache[container]=page;tabs._containerCache[page]=container
	local nav=UI.new "Button"{Name=name,Parent=tabs._instance.Bar.Tabs,LayoutOrder=container.LayoutOrder,Label="<b>"..name.."</b>",TextXAlignment=Enum.TextXAlignment.Left,
		Size=function()return UDim2.fromOffset(UI.Theme.FontSize()*6+UI.Theme.PaddingDouble().Offset,height())end,
		Activated=function()if permissions.read then UI.clearActiveStates();tabs._pages:JumpTo(container)end end}
	-- These are the installed native Tabs bindings, driven by its actual CurrentPage state.
	UI.edit(nav._content.Label,{TextTransparency=UI.tween(function()return if tabs.CurrentPage()==page then 0 elseif nav._hovering()then .125 else.5 end,UI.Theme.TweenOut)})
	UI.edit(nav._content.Label.UIPadding,{PaddingLeft=UI.Theme.Padding})
	UI.edit(nav._instance.UIStroke,{Transparency=UI.tween(function()return if tabs.CurrentPage()==page then UI.Theme.TransparencyLight elseif nav._hovering()then UI.Theme.TransparencyBalanced else 1 end,UI.Theme.TweenOut)})
	UI.edit(nav._instance,{BackgroundTransparency=UI.tween(function()return if tabs.CurrentPage()==page then UI.Theme.TransparencyHeavy elseif nav._hovering()then UI.Theme.TransparencyMax else 1 end,UI.Theme.TweenOut)})
	local panel=listPanel(page,if name=="Players"then"Search username, display name or exact UserId"else"Search report ID, reporter or target")
	panel.rows.AutomaticCanvasSize=Enum.AutomaticSize.Y;panel.rows.ScrollingDirection=Enum.ScrollingDirection.Y
	panel.page=page;panel.container=container
	-- Match Dashboard's native search-header placement without replacing its Tabs instance.
	local titleBar=K.client.dashboard.Window._instance.Frame.TitleBar
	local headerHeight=UI.compute(height)
	local moved=false
	UI.new "UIFlexItem" {Parent=panel.header,FlexMode=function()return if tabs.CurrentPage()==page and tabs.Vertical() then Enum.UIFlexMode.Fill else Enum.UIFlexMode.None end}
	local function placeHeader()
		local moving=tabs.CurrentPage()==page and tabs.Vertical() and permissions.read
		panel.header.Parent=if moving then titleBar else panel.root
		panel.header.LayoutOrder=if moving then 4 else 1
		panel.header.Size=UDim2.new(if moving then 0 else 1,0,0,headerHeight())
		local spacer=titleBar:FindFirstChild("Spacer")
		if spacer and moving then spacer.Visible=false
		elseif spacer and moved then
			local current=tabs.CurrentPage()
			local hasInput=false
			for _,name in {"Members","Bans","Commands","Logs","Settings","Players","Reports"} do
				local view=K.client.dashboard[name]
				if view and current==(view.page or view._instance) then hasInput=tabs.Vertical();break end
			end
			spacer.Visible=not hasInput
		end
		moved=moving
	end
	tabs.CurrentPage:Connect(function()task.defer(placeHeader)end)
	tabs.Vertical:Connect(function()task.defer(placeHeader)end)
	headerHeight:Connect(placeHeader)
	page:GetAttributeChangedSignal("Enabled"):Connect(placeHeader)
	placeHeader()

	local pager = Pagination.Create(name)
	local footer: any
	local loading = false
	local activeQuery = panel.search._input.Text
	local load: any
	local fill: any
	local function render(message, actionLabel, action)
		local position=panel.rows.CanvasPosition
		clear(panel.rows)
		for index,record in pager.rows do
				if name=="Players"then row(panel.rows,record,"Player",nil,nil).LayoutOrder=index else
					local group=UI.new "Frame"{Parent=panel.rows,Name="ReportRecord_"..record.id,LayoutOrder=index,BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y}
					UI.new "UIListLayout"{Parent=group,FillDirection=Enum.FillDirection.Horizontal,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UI.Theme.Padding,Wraps=true}
					local item=button(group,record.target.username.." · by "..record.author.username.." · "..DateTime.fromUnixTimestamp(record.at):ToIsoDate():sub(1,10),function()reportDetail(record)end)
					UI.edit(item,{LayoutOrder=1,Size=function()return UDim2.new(1,-height()-UI.Theme.Padding().Offset,0,height())end})
					UI.edit(item._content.Label,{TextWrapped=true,TextSize=UI.Theme.FontSizeSmall})
					tooltip(item,"Report "..record.id)
					local remove=button(group,"X",function()confirmReportRemoval(record,function()load(nil)end)end,permissions.removeReport==true and record.removalToken~=nil,{Padding=UDim.new()})
					remove._instance.Name="RemoveReport";UI.edit(remove,{LayoutOrder=2,Size=function()return UDim2.fromOffset(height(),height())end})
					tooltip(remove,if permissions.removeReport then "Remove this report; preserve staff audit." else "RemoveReport permission required.")
				end
		end
		panel.rows.CanvasPosition=position
		local summary=(if permissions.verification then "SYNTHETIC · " else "").."Page "..pager.number.." · "..#pager.rows.." "..string.lower(name)
		panel.status.Text=summary..(if message then " · "..message elseif #pager.rows==0 then " · No matches" else "")
		if actionLabel then
			footer=button(panel.rows,actionLabel,action);footer._instance.Name="ModerationPageFooter";footer._instance.LayoutOrder=1000
		end
	end
	fill=function()
		if loading or not permissions.read then return end
		loading=true
		local epoch=panel.epoch
		local query=panel.search._input.Text
		local batches=0
		local function finish(message, label)
			loading=false;render(message,label,fill)
		end
		local step: any
		step=function()
			if epoch~=panel.epoch or not permissions.read then return end
			if pager.HasNext() then
				loading=false
				render(nil,"Next page",function()
					pager.Advance();panel.rows.CanvasPosition=Vector2.zero;fill()
				end)
				return
			end
			if not pager.NeedsRead() then finish(nil,nil);return end
			if batches>=Pagination.BatchLimit then finish("More storage batches remain; continue loading this page.","Continue loading");return end
			batches+=1;render("Loading matches…",nil,nil)
			request(name,{query=query,cursor=pager.cursor},function(ok,result)
				if epoch~=panel.epoch or not permissions.read then return end
				if not ok then finish("Loading interrupted. "..result.message,"Retry / Continue");return end
				pager.Accept(result);step()
			end)
		end
		step()
	end
	-- This server is drawn from the live player list; only the warning counts come from the server.
	local scope = if name=="Players" then "Server" else "All"
	local counts, serverNote = {}, nil
	local function renderServer()
		if scope~="Server" or not permissions.read then return end
		local query=string.lower(panel.search._input.Text:match("^%s*(.-)%s*$")or"")
		local people={}
		for _,p in Players:GetPlayers()do
			if query==""or tostring(p.UserId)==query or string.find(string.lower(p.Name),query,1,true)or string.find(string.lower(p.DisplayName),query,1,true)then
				table.insert(people,{userId=p.UserId,username=p.Name,displayName=p.DisplayName,warningCount=counts[p.UserId]})
			end
		end
		table.sort(people,function(a,b)return string.lower(a.username)<string.lower(b.username)end)
		local position=panel.rows.CanvasPosition
		clear(panel.rows)
		for index,person in people do row(panel.rows,person,"Player",nil,nil).LayoutOrder=index end
		panel.rows.CanvasPosition=position
		panel.status.Text=(if #people==0 then"No match here. Try All players."else #people..(if #people==1 then" player"else" players").." here")..(if serverNote then" · "..serverNote else"")
	end
	local function loadServer()
		panel.epoch+=1;loading=false
		local epoch=panel.epoch
		serverNote="Loading warnings…";renderServer()
		request("ServerWarnings",{},function(ok,result)
			if epoch~=panel.epoch or not permissions.read then return end
			counts={};serverNote=nil
			if ok then for _,record in result.rows do counts[record.userId]=record.warningCount end end
			for _,p in Players:GetPlayers()do if counts[p.UserId]==nil then serverNote="Some warnings didn't load. Press Go."end end
			renderServer()
		end)
	end
	if name=="Players"then
		panel.status.LayoutOrder=3;panel.rows.LayoutOrder=4
		scopeTabs(panel.root,"PlayerScope",2,function(value)scope=value;load(nil)end)
		Players.PlayerAdded:Connect(function()if page.Visible and scope=="Server"then load(nil)end end)
		Players.PlayerRemoving:Connect(function()task.defer(function()if page.Visible then renderServer()end end)end)
	end
	load=function(_cursor)
		activeQuery=panel.search._input.Text
		panel.epoch+=1;loading=false;pager=Pagination.Create(name)
		panel.rows.CanvasPosition=Vector2.zero
		if not permissions.read then clear(panel.rows);panel.status.Text="Staff permission required.";return end
		if scope=="Server"then loadServer()else fill()end
	end
	-- Editing invalidates in-flight work immediately. Go/Enter deliberately starts the new search.
	panel.search._input:GetPropertyChangedSignal("Text"):Connect(function()
		if activeQuery==panel.search._input.Text then return end
		activeQuery=panel.search._input.Text
		if scope=="Server"then renderServer();return end
		panel.epoch+=1;loading=false;pager=Pagination.Create(name);clear(panel.rows)
		panel.status.Text="Search changed · press Go or Enter."
	end)

	panel.load=load
	UI.edit(panel.refresh,{Activated=function()load(nil)end});tooltip(panel.refresh,"Search / Refresh "..name)
	panel.search._input.FocusLost:Connect(function(enter)if enter then load(nil)end end)
	page:GetPropertyChangedSignal("Visible"):Connect(function()if page.Visible and permissions.read then load(nil)end end)
	table.insert(staffTabs,{button=nav,page=page,container=container})
	K.client.dashboard[name]=panel
	return panel
end
applyPermissions=function(value)
	local reportRemovalChanged=permissions.removeReport~=value.removeReport
	local removalChanged=permissions.remove~=value.remove
	permissions=value
	for _,tab in staffTabs do tab.button._instance.Visible=value.read;tab.container.Visible=value.read;tab.page:SetAttribute("Enabled",value.read)end
	for permission,row in settingRows do row.Label(permission.." · "..tostring(value.permissions and value.permissions[permission]or"Staff configured")..(if value.settings then" · Click to change"else" · Read only"));active(row,value.settings==true)end
	if value.read and reportRemovalChanged and log and log.page.Visible then log.load(nil)end
	if report and report.update then report.update()end
	if value.read and removalChanged and historyWindow and historyWindow.native._instance.Visible then historyWindow.reload()end
	if not value.read then
		for _,view in{directory,log}do if view then view.epoch+=1;clear(view.rows);view.page.Visible=false end end
		for view in privateWindows do view.native._instance:Destroy()end;privateWindows={}
		local tabs=K.client.dashboard.Tabs
		for _,tab in staffTabs do if tabs._pages.CurrentPage==tab.container then for container,page in tabs._pageCache do if page.Name=="Members"then tabs._pages:JumpTo(container);break end end end end
	end
end
function Controller.Attach(interface)
	if attached then return end;attached=true;K=interface;UI=K.UI
	local deadline=os.clock()+30
	repeat task.wait()until(K.client and K.client.dashboard and K.client.dashboard.Tabs)or os.clock()>deadline
	if not K.client or not K.client.dashboard or not K.client.dashboard.Tabs._containerCache then warn("[Moderation] Unsupported native Kohl navigation.");return end
	K.Remote.StrategyModerationPush:Connect(function(action,payload)
		if action=="Response"then local item=pending[payload.requestId];pending[payload.requestId]=nil;if item then item.done=true;item.callback(payload.ok,if payload.ok then payload.result else{message=payload.message})end
		elseif action=="ReportsChanged" and permissions.read then
			if log and log.page.Visible then log.load(nil)end
			if detailWindow then detailWindow.native._instance:Destroy();detailWindow=nil end
		elseif action=="WarningChanged" and permissions.read then
			if directory and directory.page.Visible then directory.load(nil)end
			if historyWindow and historyWindow.target==payload.target and historyWindow.native._instance.Visible then historyWindow.reload()end
		elseif action=="Open"then applyPermissions(payload);showReport()
		elseif action=="Status"then applyPermissions(payload)
		elseif action=="Notification"and permissions.read then
			if noticeWindow then noticeWindow.native._instance:Destroy()end
			local toast=window("Player report saved",true);noticeWindow=toast;sensitive(toast);text(toast.content,payload.message,true)
			button(toast.content,"Open Reports",function()toast.native._instance.Visible=false;K.client.dashboard.Window._instance.Visible=true;if K.client.dashboard.Tabs.CurrentPage()==log.page then log.load(nil)else K.client.dashboard.Tabs._pages:JumpTo(log.container)end end)
			button(toast.content,if payload.jobId==""then"Studio JobId unavailable"else"JobId: "..payload.jobId,function()Controller.Copy("Submission server JobId",payload.jobId)end,payload.jobId~="")
		end
	end)
	for _,child in K.client.dashboard.Tabs._instance.Bar.Tabs:GetChildren()do if child:IsA("GuiObject")and child.LayoutOrder<100 then child.LayoutOrder*=10 end end
	directory=staffPage("Players");log=staffPage("Reports")
	local settings=K.client.dashboard.Settings
	if settings and settings._scroller then
		local list=UI.new "List"{Name="Moderation permissions",Parent=settings._scroller,Label="MODERATION PERMISSIONS",Collapsible=true,LayoutOrder=8}
		for _,permission in{"Submit","Read","Warn","RemoveWarn","RemoveReport"}do
			local choices=if permission=="Submit"then{"Everyone","Moderator","Admin","SuperAdmin","Off"}else{"Moderator","Admin","SuperAdmin","Off"}
			-- Two presses, because it changes what every moderator may do.
			local item, sure
			item=button(list,permission.." · Loading policy…",function()
				if not permissions.settings then return end
				if not sure then
					sure=true;item.Label(permission.." · Press again to change")
					task.delay(4,function()if sure then sure=false;applyPermissions(permissions)end end)
					return
				end
				sure=false
				local role=permissions.permissions and permissions.permissions[permission];local index=table.find(choices,role)or 1
				request("Setting",{permission=permission,role=choices[index%#choices+1]},function(ok,result)if ok then permissions.permissions=result.permissions;applyPermissions(permissions)end end)
			end,false)
			settingRows[permission]=item
		end
	end
	request("Status",{},function(ok,result)if ok then applyPermissions(result)end end)
end
-- For the Servers tab. The server decides who may ask.
function Controller.Servers(callback) if K then request("Servers",{},callback)end end
function Controller.JoinServer(id:string,callback) if K then request("JoinServer",{id=id},callback)end end
-- Whether this player is staff or a tester. For showing buttons only: the server checks every request itself.
function Controller.IsStaff():boolean
	local me=Players.LocalPlayer
	return me:GetAttribute("_StaffServerAuthorized")==true or me:GetAttribute("_GameTesterAuthorized")==true
end
function Controller.StaffChanged(run:()->())
	for _,name in{"_StaffServerAuthorized","_GameTesterAuthorized"}do Players.LocalPlayer:GetAttributeChangedSignal(name):Connect(run)end
end
-- Opens the admin panel the way its own button does, so Kohl still decides who may.
function Controller.OpenPanel()
	local client=K and K.client
	if not Controller.IsStaff() or not client or not client.dashboard or not client.dashboard.Window then return end
	-- A second try when Kohl's button still counted as pressed.
	for _=1,2 do if not client.dashboard.Window._instance.Visible then client.hotkeys.dashboard.callback()end end
end
-- A command run from the panel shows its answer on the screen behind it; on a phone the panel makes way.
function Controller.MakeWay()
	local dashboard=K and K.client and K.client.dashboard
	if Device.IsPhone()and dashboard and dashboard.Window then dashboard.Window._instance.Visible=false end
end
function Controller.CanRead():boolean return permissions.read==true end
function Controller.CanSubmit():boolean return permissions.submit==true end
return Controller
