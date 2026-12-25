--!strict
-- Where the campaign map is drawn. Roblox draws nothing farther from the camera than a limit it picks from the graphics
-- level: about 500 studs at the lowest, while this map is seen from up to 3,700. When the limit is too short, the same
-- scene is drawn as a small copy close to the camera instead, which looks the same on screen.
-- Everything else works in real places and passes them through here.
local Stage = {}

local SCALE = 0.11
-- High above the real map, so neither is ever in the other's view.
local REAL_MIDDLE, SMALL_MIDDLE = Vector3.new(6000, 0, 0), Vector3.new(6000, 9000, 0)
Stage.IsSmall = false
Stage.Scale = SCALE

local listeners: { () -> () } = {}

-- The one switch for the small copy: the attribute SmallMapCopy on Workspace, or ;smallmap in a match. On unless it is false.
function Stage.Allowed(): boolean return workspace:GetAttribute("SmallMapCopy") ~= false end

-- A real place, as a place in the small copy whether or not it is showing.
function Stage.Small(place: CFrame): CFrame
	return place.Rotation + ((place.Position - REAL_MIDDLE) * SCALE + SMALL_MIDDLE)
end
function Stage.At(place: CFrame): CFrame
	return if Stage.IsSmall then Stage.Small(place) else place
end
function Stage.Size(size: Vector3): Vector3
	return if Stage.IsSmall then size * SCALE else size
end
-- Back from where something is drawn to where it really is.
function Stage.Real(point: Vector3): Vector3
	return if Stage.IsSmall then (point - SMALL_MIDDLE) / SCALE + REAL_MIDDLE else point
end
-- `frames` are real places; they are changed on the way.
function Stage.Move(parts: { BasePart }, frames: { CFrame })
	if Stage.IsSmall then
		for index, place in frames do frames[index] = Stage.Small(place) end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end
-- Told after a switch, to put everything already standing where it now belongs.
function Stage.OnSwitch(listener: () -> ()) table.insert(listeners, listener) end
function Stage.Switch(small: boolean)
	if Stage.IsSmall == small then return end
	Stage.IsSmall = small
	for _, listener in listeners do listener() end
end

return Stage
