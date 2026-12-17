--!strict

-- How a chat speaker looks. Messages and the admin Logs both use this, so they always match.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config.CommunicationsConfig)
local RealmColors = require(ReplicatedStorage.Shared.Config.RealmColors)
local Theme = require(script.Parent.PrototypeGuiTheme)
local ChatIdentity = {}

-- Chat text as typed, whether or not Roblox escaped it.
function ChatIdentity.Typed(text: string): string
	for _, pair in { { "&lt;", "<" }, { "&gt;", ">" }, { "&quot;", "\"" }, { "&apos;", "'" }, { "&amp;", "&" } } do
		text = string.gsub(text, pair[1], pair[2])
	end
	return text
end

function ChatIdentity.Safe(text: string): string
	text = string.gsub(text, "&", "&amp;")
	text = string.gsub(text, "<", "&lt;")
	return (string.gsub(text, ">", "&gt;"))
end

function ChatIdentity.Tint(text: string, color: Color3): string
	return "<font color=\"#" .. color:ToHex() .. "\">" .. ChatIdentity.Safe(text) .. "</font>"
end

-- The map's color for a ruler, readable on a dark panel.
function ChatIdentity.RulerColor(index: any): Color3
	return if typeof(index) == "number" then RealmColors.Readable(index) else Theme.Colors.textPrimary
end

-- Both return the plain words, then the colored version.
-- Title in the realm's map color, name in the ruler's own. The admin Logs color the name by staff rank.
function ChatIdentity.Name(speaker: any, richName: string?): (string, string)
	-- Nobody has a title before the match starts.
	if speaker.title == "" then return speaker.name, richName or ChatIdentity.Tint(speaker.name, ChatIdentity.RulerColor(nil)) end
	return "[" .. speaker.title .. "] " .. speaker.name,
		ChatIdentity.Tint("[" .. speaker.title .. "] ", ChatIdentity.RulerColor(speaker.realmColor or speaker.color))
		.. (richName or ChatIdentity.Tint(speaker.name, ChatIdentity.RulerColor(speaker.color)))
end

-- The speaker's highest standing, or nothing.
function ChatIdentity.Badge(speaker: any): (string, string)
	local badge = Config.Badges[speaker.badge or ""]
	if not badge then return "", "" end
	local note = speaker.badgeText or badge.text
	return "  ·  " .. note, "  ·  " .. ChatIdentity.Tint(note, badge.color)
end

return ChatIdentity
