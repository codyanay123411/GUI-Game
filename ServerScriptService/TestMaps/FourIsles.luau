--!strict
-- For testing only, never for players: a wide map of four uneven islands, to prove that nothing depends on the Vale.
-- Drawn by this script instead of by hand; its look doesn't matter. Offer hands it out, in Studio alone.
type Point = { x: number, y: number }
local dice = Random.new(11)
local NAMES = ("Alder Birch Cinder Drake Ember Fallow Gorse Heath Islay Juniper Kestrel Larch Marrow Nettle Osier Pike Quill Rowan Sedge Thistle Umber Vetch"):split(" ")
local TERRAIN = { "Plain", "Forest", "Mountain" }
local territories: { any }, regions: { any } = {}, {}
local function near(value: number, by: number): number return math.round((value + dice:NextNumber(-by, by)) * 100) / 100 end

-- A block of provinces with crooked edges. `skip` leaves holes for bays; `regionOf` names each province's region.
local function island(name: string, left: number, top: number, widths: { number }, heights: { number }, skip: { [string]: boolean }, regionOf: (number, number) -> string?)
	local corners: { [string]: Point }, lines: { [string]: { Point } } = {}, {}
	local x = left
	for column = 1, #widths + 1 do
		local y = top
		for row = 1, #heights + 1 do
			corners[column .. "," .. row] = { x = near(x + 14 * math.cos(row * 2), 9), y = near(y + 16 * math.sin(column), 9) }
			y += heights[row] or 0
		end
		x += widths[column] or 0
	end
	-- Two neighbors walk the same line in opposite directions, so they share its exact points.
	local function line(from: string, to: string): { Point }
		local back = lines[to .. ">" .. from]
		if back then
			local turned = {}
			for index = #back, 1, -1 do table.insert(turned, back[index]) end
			return turned
		end
		local a, b, out = corners[from], corners[to], {}
		for part = 1, 3 do
			table.insert(out, { x = near(a.x + (b.x - a.x) * part / 4, 6), y = near(a.y + (b.y - a.y) * part / 4, 6) })
		end
		lines[from .. ">" .. to] = out
		return out
	end
	for row = 1, #heights do
		for column = 1, #widths do
			if skip[column .. "," .. row] then continue end
			local ring = { column .. "," .. row, (column + 1) .. "," .. row, (column + 1) .. "," .. (row + 1), column .. "," .. (row + 1) }
			local polygon = {}
			for index, from in ring do
				table.insert(polygon, corners[from])
				for _, point in line(from, ring[index % 4 + 1]) do table.insert(polygon, point) end
			end
			local called = NAMES[#territories + 1]
			table.insert(territories, { id = called:lower(), displayName = called, island = name, terrain = TERRAIN[dice:NextInteger(1, 3)], baseGoldIncome = 5, polygon = polygon })
			local wanted = regionOf(column, row)
			if not wanted then continue end
			local found = nil
			for _, region in regions do if region.displayName == wanted then found = region end end
			if not found then found = { id = wanted:lower(), displayName = wanted, provinces = {} }; table.insert(regions, found) end
			table.insert(found.provinces, called:lower())
		end
	end
end
island("Longarm", 0, 0, { 120, 95, 130, 85, 120 }, { 110, 130 }, { ["4,2"] = true, ["5,2"] = true }, function(column) return if column < 3 then "Westhook" else "Eastreach" end)
island("Horseshoe", 760, 40, { 105, 120, 110, 95 }, { 95, 115, 100 }, { ["2,3"] = true, ["3,3"] = true, ["2,2"] = true }, function(_, row) return if row == 1 then "Crownbay" else "Baywatch" end)
island("Skerries", 330, 400, { 90, 110, 100, 90 }, { 85 }, {}, function() return "Skerry" end)
island("Lonestone", 1330, 330, { 130 }, { 125 }, {}, function() return nil end)

return require(game:GetService("ReplicatedStorage").Shared.Util.MapSetup).Finish({
	mapId = "test_four_isles", displayName = "Test map",
	territories = territories, regions = regions, unclaimedDefenders = 300,
	victory = { type = "Domination", territoryControlPercent = 0.70 },
})
