--!strict
-- Every short message to the player goes through here. The match screen shows it on its news line; without that screen
-- (old screens, waiting room, lobby) it is the notice box over the map, one message at a time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local News = {}
-- A message appeared where there was none.
News.Shown = Instance.new("BindableEvent")
-- Set by the match screen. Returns whether it took the message.
News.Take = nil :: ((message: string, seconds: number) -> boolean)?

local token = 0
local function box(): Frame
	return ((Players.LocalPlayer :: any).PlayerGui:WaitForChild("HierarchyPrototypeGui") :: any):WaitForChild("ResultToast")
end

-- `kind` colors a staff message: "ok" or "error".
function News.Show(message: string, seconds: number?, kind: string?)
	local take = News.Take
	if take and take(message, seconds or 6) then return end
	token += 1
	local mine = token
	local toast = box()
	if kind then Theme.applyToast(toast, kind) end
	(toast:WaitForChild("Label") :: TextLabel).Text = message
	if not toast.Visible then toast.Visible = true; News.Shown:Fire() end
	task.delay(seconds or 6, function() if mine == token then toast.Visible = false end end)
end
function News.Clear()
	token += 1
	box().Visible = false
end
MatchIntent.OnChanged(News.Clear)

return News
