--!strict
-- The fixed places of every screen, in screen points. Each kind of thing has one place, so nothing covers anything.
-- Places come from the screen's size alone. What is shown never moves another place; it only decides how tall a card is.
local TextService = game:GetService("TextService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Device = require(script.Parent.DeviceController)
local Places = {}

export type Places = {
	-- `phone`: a small screen, with room for one thing at a time.
	phone: boolean, scale: number, gap: number,
	-- How tall a button is. Never under 40 for fingers.
	button: number,
	-- Top row: the line, then the three buttons that are always there. The same places on the map, while walking and in the lobby.
	Line: Rect, People: Rect, Chat: Rect, Crest: Rect,
	-- Left column.
	Switch: Rect, SmallMap: Rect,
	-- Under the top line. `Answer` is as wide as its card and as tall as it may get.
	News: Rect, Answer: Rect,
	-- What you picked, from the bottom edge up. The corners beside it stay free for thumbs.
	Here: Rect,
	-- An open page.
	Page: Rect,
}

function Places.Measure(words: string, size: number, bold: boolean?): number
	return math.ceil(TextService:GetTextSize(words, Theme.AppliedTextSize(size), if bold then Enum.Font.GothamBold else Enum.Font.Gotham, Vector2.new(4000, 100)).X)
end

function Places.For(gui: ScreenGui): Places
	local size, scale, phone = gui.AbsoluteSize, Theme.Presentation.UIScale, Device.IsSmall()
	local touch = Device.UsesTouch()
	local gap = if phone then 4 else 8
	local button = math.ceil((if touch then 40 else 34) * math.max(1, scale))
	-- Beside Roblox's own buttons when there is room, otherwise on a row under them.
	local left, barY = Device.Bar(gui)
	local tile = math.ceil((if touch then 46 else 44) * math.max(1, scale))
	local wideTile = math.max(tile, Places.Measure("People", 11, true) + 10)
		-- Room for the key in the corner.
		+ (if touch then 0 else 16)
	local top = if barY < 0 then math.max(math.floor(barY + 15 - tile / 2), barY + 1) else gap
	local under = math.max(top + tile, 0) + gap
	local right = size.X - gap
	local function button3(fromRight: number): Rect
		local x = right - fromRight * (wideTile + gap)
		return Rect.new(x - wideTile, top, x, top + tile)
	end
	local crest, chat, people = button3(0), button3(1), button3(2)
	local lineTall = math.min(button, math.ceil(34 * scale))
	local lineTop = if barY < 0 then math.floor(barY + 15 - lineTall / 2) else top + math.floor((tile - lineTall) / 2)
	local line = Rect.new(left, lineTop, math.max(left + 100, people.Min.X - gap), lineTop + lineTall)
	local column = math.floor(math.min((if phone then 118 else 184) * scale, size.X * 0.24))
	local switch = Rect.new(gap, under, gap + column, under + button + 4)
	local small = Rect.new(gap, switch.Max.Y + gap, gap + column, switch.Max.Y + gap + math.floor(column * 0.82))
	local card = math.floor(math.min((if phone then 200 else 216) * scale, size.X * 0.36))
	local bottom = size.Y - gap
	local answer = Rect.new(right - card, under, right, bottom)
	local newsLeft, newsMost = gap, answer.Min.X - gap
	local news = Rect.new(newsLeft, under, math.min(newsMost, newsLeft + 520 * scale), under + math.ceil(30 * scale))
	-- On a phone the thumbs rest in the bottom corners.
	local thumb = if phone then math.max(110, size.X * 0.17) else gap
	local wide = math.floor(math.min(size.X - thumb * 2, (if phone then 430 else 470) * scale))
	local here = Rect.new(math.floor((size.X - wide) / 2), under, math.floor((size.X + wide) / 2), bottom)
	-- A computer has room beside a page, so the answer moves there. A phone's page starts under it instead.
	local page = Rect.new(newsLeft, under, right, bottom)
	return {
		phone = phone, scale = scale, gap = gap, button = button,
		Line = line, People = people, Chat = chat, Crest = crest, Switch = switch, SmallMap = small, News = news, Answer = answer, Here = here,
		Page = page,
	}
end

-- The same place, starting lower: how a page makes room for something to answer.
function Places.Under(place: Rect, y: number): Rect
	return Rect.new(place.Min.X, math.max(place.Min.Y, y), place.Max.X, place.Max.Y)
end

function Places.Put(item: GuiObject, place: Rect, tall: number?, fromBottom: boolean?)
	local height = math.min(tall or place.Height, place.Height)
	item.Position = UDim2.fromOffset(place.Min.X, if fromBottom then place.Max.Y - height else place.Min.Y)
	item.Size = UDim2.fromOffset(place.Width, height)
end

return Places
