--!strict
-- The fixed places of every screen, in screen points. Each kind of thing has one place, so nothing covers anything.
-- Places come from the screen's size alone. What is shown never moves another place; it only decides how tall a card is.
local TextService = game:GetService("TextService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Device = require(script.Parent.DeviceController)
local Places = {}

export type Places = {
	phone: boolean, scale: number, gap: number,
	-- How tall a button is. Never under 40 for fingers.
	button: number,
	-- Top row. `Side` is Find me on the map and Chat while walking.
	Line: Rect, Side: Rect, Menu: Rect,
	-- Left column.
	Switch: Rect, SmallMap: Rect,
	-- Under the top line. `Answer` is as wide as its card and as tall as it may get.
	News: Rect, Answer: Rect,
	-- What you picked, from the bottom edge up. The corners beside it stay free for thumbs.
	Here: Rect,
	-- A page, and the menu under its button.
	Page: Rect, MenuBox: Rect,
}

function Places.Measure(words: string, size: number, bold: boolean?): number
	return math.ceil(TextService:GetTextSize(words, Theme.AppliedTextSize(size), if bold then Enum.Font.GothamBold else Enum.Font.Gotham, Vector2.new(4000, 100)).X)
end

function Places.For(gui: ScreenGui): Places
	local size, scale, phone = gui.AbsoluteSize, Theme.Presentation.UIScale, Device.IsPhone()
	local gap = if phone then 4 else 8
	local button = math.ceil((if phone or Device.UsesTouch() then 40 else 34) * math.max(1, scale))
	-- Beside Roblox's own buttons when there is room, otherwise on a row under them.
	local left, barY = Device.Bar(gui)
	local top = if barY < 0 then math.floor(barY + 15 - button / 2) else gap
	local under = math.max(top + button, 0) + gap
	local right = size.X - gap
	local pad = if phone then 20 else 44
	local menu = Rect.new(right - Places.Measure("Menu", 14, true) - pad, top, right, top + button)
	-- As wide as the longer of its two words, so it stays put between map and walking.
	local side = Rect.new(menu.Min.X - gap - Places.Measure("Find me", 14, true) - pad, top, menu.Min.X - gap, top + button)
	local lineTall = math.min(button, math.ceil(32 * scale))
	local lineTop = top + math.floor((button - lineTall) / 2)
	local line = Rect.new(left, lineTop, math.max(left + 100, side.Min.X - gap), lineTop + lineTall)
	local column = math.floor(math.min((if phone then 118 else 184) * scale, size.X * 0.24))
	local switch = Rect.new(gap, under, gap + column, under + button + 4)
	local small = Rect.new(gap, switch.Max.Y + gap, gap + column, switch.Max.Y + gap + math.floor(column * 0.82))
	local card = math.floor(math.min((if phone then 200 else 216) * scale, size.X * 0.36))
	local bottom = size.Y - gap
	local answer = Rect.new(right - card, under, right, bottom)
	local newsLeft, newsMost = switch.Max.X + gap, answer.Min.X - gap
	local news = Rect.new(newsLeft, under, math.min(newsMost, newsLeft + 520 * scale), under + math.ceil(30 * scale))
	-- On a phone the thumbs rest in the bottom corners.
	local thumb = if phone then math.max(110, size.X * 0.17) else gap
	local wide = math.floor(math.min(size.X - thumb * 2, (if phone then 430 else 470) * scale))
	local here = Rect.new(math.floor((size.X - wide) / 2), small.Max.Y + gap, math.floor((size.X + wide) / 2), bottom)
	-- A computer has room for both, so a page stops before the answers. A phone's page starts under them instead.
	local page = Rect.new(newsLeft, under, if phone then right else math.min(newsMost, newsLeft + 720 * scale), bottom)
	local menuWide = math.floor(math.min(330 * scale, right - newsLeft))
	return {
		phone = phone, scale = scale, gap = gap, button = button,
		Line = line, Side = side, Menu = menu, Switch = switch, SmallMap = small, News = news, Answer = answer, Here = here,
		Page = page, MenuBox = Rect.new(right - menuWide, under, right, bottom),
	}
end

-- The same place, starting lower: how a page or the menu makes room for something to answer.
function Places.Under(place: Rect, y: number): Rect
	return Rect.new(place.Min.X, math.max(place.Min.Y, y), place.Max.X, place.Max.Y)
end

function Places.Put(item: GuiObject, place: Rect, tall: number?, fromBottom: boolean?)
	local height = math.min(tall or place.Height, place.Height)
	item.Position = UDim2.fromOffset(place.Min.X, if fromBottom then place.Max.Y - height else place.Min.Y)
	item.Size = UDim2.fromOffset(place.Width, height)
end

return Places
