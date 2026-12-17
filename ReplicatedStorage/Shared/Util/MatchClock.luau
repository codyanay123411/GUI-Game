--!strict
-- How much land wins at a given moment. Pure; the server decides with it and screens count down with it.
local Config = require(script.Parent.Parent.Config.MatchSettingsConfig)
local Clock = {}
-- Server time is a large number, so a step may land a hair early.
local EPSILON = 0.001

function Clock.Share(base: number, length: number, elapsed: number): number
	local share = base
	if length > 0 then
		for _, step in Config.Ending do
			if elapsed + EPSILON >= step.after * length then share = math.min(share, step.share) end
		end
	end
	return share
end

-- The next drop: the seconds into the match when it happens, and the share needed from then on.
function Clock.Next(base: number, length: number, elapsed: number): (number?, number?)
	if length > 0 then
		local now = Clock.Share(base, length, elapsed)
		for _, step in Config.Ending do
			if elapsed + EPSILON < step.after * length and step.share < now then return step.after * length, step.share end
		end
	end
	return nil, nil
end

function Clock.Required(total: number, share: number): number
	return math.ceil(total * share)
end

return Clock
