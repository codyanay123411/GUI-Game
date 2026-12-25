--!strict
-- Finds anything on a screen that covers something else, runs off the edge, cuts its words or is too small to press.
-- Direct children of the screen are the places; what is inside one of them must stay inside it.
local GuiService = game:GetService("GuiService")
local Device = require(script.Parent.DeviceController)
local Check = {}

local function box(item: GuiObject): Rect
	local at, size = item.AbsolutePosition, item.AbsoluteSize
	return Rect.new(at.X, at.Y, at.X + size.X, at.Y + size.Y)
end
local function overlap(a: Rect, b: Rect): Vector2
	return Vector2.new(math.min(a.Max.X, b.Max.X) - math.max(a.Min.X, b.Min.X), math.min(a.Max.Y, b.Max.Y) - math.max(a.Min.Y, b.Min.Y))
end
local function seen(item: Instance, top: Instance): boolean
	local at: Instance? = item
	while at and at ~= top do
		if at:IsA("GuiObject") and not at.Visible then return false end
		at = at.Parent
	end
	return true
end

-- Every problem in words, and how much of the screen is covered, from 0 to 1.
function Check.Run(gui: ScreenGui): ({ string }, number)
	local problems: { string } = {}
	local inset = GuiService:GetGuiInset()
	local screen = Rect.new(0, -inset.Y, gui.AbsoluteSize.X, gui.AbsoluteSize.Y)
	local free = GuiService.TopbarInset
	local places: { { name: string, box: Rect } } = {}
	local covered = 0
	for _, item in gui:GetChildren() do
		if not item:IsA("GuiObject") or not item.Visible then continue end
		local own = box(item)
		covered += own.Width * own.Height
		if own.Min.X < screen.Min.X - 0.5 or own.Max.X > screen.Max.X + 0.5 or own.Min.Y < screen.Min.Y - 0.5 or own.Max.Y > screen.Max.Y + 0.5 then
			table.insert(problems, item.Name .. " runs off the screen")
		end
		if own.Min.Y < -1 and (own.Min.X < free.Min.X - 0.5 or own.Max.X > free.Max.X + 0.5) then table.insert(problems, item.Name .. " covers Roblox's buttons") end
		for _, other in places do
			local shared = overlap(own, other.box)
			if shared.X > 0.5 and shared.Y > 0.5 then table.insert(problems, `{item.Name} covers {other.name}`) end
		end
		table.insert(places, { name = item.Name, box = own })
		for _, part in item:GetDescendants() do
			if not part:IsA("GuiObject") or not seen(part, item) then continue end
			local inside = box(part)
			local scrolls = part:FindFirstAncestorWhichIsA("ScrollingFrame") ~= nil
			if not scrolls and part.Name ~= "Edge" and part.Name ~= "Gold" and (inside.Min.X < own.Min.X - 1 or inside.Max.X > own.Max.X + 1 or inside.Min.Y < own.Min.Y - 1 or inside.Max.Y > own.Max.Y + 1) then
				table.insert(problems, `{item.Name}: {part.Name} sticks out`)
			end
			if (part:IsA("TextLabel") or part:IsA("TextButton")) and part.Text ~= "" and not part.TextFits then table.insert(problems, `{item.Name}: "{part.ContentText}" is cut off`) end
			if part:IsA("GuiButton") and (Device.IsPhone() or Device.UsesTouch()) and (inside.Height < 39.5 or inside.Width < 39.5) then
				table.insert(problems, `{item.Name}: {part.Name} is too small to press`)
			end
			-- Neighbours inside the same card must not touch each other either.
			if part:IsA("GuiButton") or part:IsA("TextLabel") then
				for _, other in (part.Parent :: Instance):GetChildren() do
					if other == part or not (other:IsA("GuiButton") or other:IsA("TextLabel")) or not other.Visible then continue end
					local shared = overlap(inside, box(other))
					if shared.X > 0.5 and shared.Y > 0.5 and part.Name < other.Name then table.insert(problems, `{item.Name}: {part.Name} covers {other.Name}`) end
				end
			end
		end
	end
	return problems, covered / (screen.Width * screen.Height)
end

return Check
