--!strict
-- Purchase rules shared by the server's decision and the buyer's preview.
local Config = require(script.Parent.Parent.Config.LandPurchaseConfig)
local BuildingConfig = require(script.Parent.Parent.Config.BuildingConfig)
local Policy = {}

-- Whole gold. `levels` and `damaged` are keyed by building; a Capital can't be sold.
function Policy.Price(levels: { [string]: number }, damaged: { [string]: boolean }): number
	local value = Config.BaseValue
	for _, kind in { "Farm", "Town", "Castle" } do
		local cost = 0
		for level = 1, levels[kind] or 0 do cost += (BuildingConfig :: any)[kind .. "Costs"][level] end
		value += if damaged[kind] then cost * Config.DamagedPercent / 100 else cost
	end
	return math.round(value * Config.PricePercent / 100)
end

function Policy.Clock(seconds: number): string
	local left = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", left // 60, left % 60)
end

export type Facts = {
	ended: boolean,
	-- Owned by a player who is the buyer's direct vassal.
	vassals: boolean,
	capital: boolean,
	holdings: number,
	contested: boolean,
	sailing: boolean,
	protectedFor: number,
	waitFor: number,
	gold: number,
	price: number,
}

-- Why this province can't be bought, or nil when it can.
function Policy.Reason(facts: Facts): string?
	if facts.ended then return "The match is over." end
	if not facts.vassals then return "Only a player vassal's land can be bought." end
	if facts.capital then return "You can't buy their Capital." end
	if facts.holdings < 2 then return "You can't buy their last province." end
	if facts.contested then return "This province is under attack." end
	if facts.sailing then return "Their ships are still sailing from here." end
	if facts.protectedFor > 0 then return "You just beat them. Wait " .. Policy.Clock(facts.protectedFor) .. "." end
	if facts.waitFor > 0 then return "You can buy land again in " .. Policy.Clock(facts.waitFor) .. "." end
	if facts.gold < facts.price then return string.format("You need %g more gold.", math.ceil((facts.price - facts.gold) * 10) / 10) end
	return nil
end

export type TakeBackFacts = {
	ended: boolean,
	-- Held by an AI lord who serves the asker directly.
	lord: boolean,
	contested: boolean,
	-- The asker is in a battle of their own.
	fighting: boolean,
	waitFor: number,
	gold: number,
	price: number,
}

-- Why a lord's province can't be taken back, or nil when it can.
function Policy.TakeBackReason(facts: TakeBackFacts): string?
	if facts.ended then return "The match is over." end
	if not facts.lord then return "Only your own lord's land can be taken back." end
	if facts.contested then return "This province is under attack." end
	if facts.fighting then return "You're in a battle." end
	if facts.waitFor > 0 then return "You can take or buy land again in " .. Policy.Clock(facts.waitFor) .. "." end
	if facts.gold < facts.price then return string.format("You need %g more gold.", math.ceil((facts.price - facts.gold) * 10) / 10) end
	return nil
end

-- How many of the lord's troops come back: as many as the army has room for once the land, and its Town, is yours again.
function Policy.Returning(lordTroops: number, total: number, townLevel: number, cap: number): number
	local room = cap + (BuildingConfig.TownCapacity[townLevel] or 0) - total
	return math.max(0, math.min(lordTroops, room))
end

return Policy
