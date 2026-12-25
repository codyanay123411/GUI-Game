--!strict
-- Everything one map's drawing holds on to, so it can all be let go when a match gets another map.
local Scope = {}
export type Scope = { Connect: (signal: any, handler: (...any) -> ()) -> (), Add: (undo: () -> ()) -> (), Clean: () -> () }

function Scope.New(): Scope
	local undo: { () -> () } = {}
	return {
		Connect = function(signal, handler)
			local connection = signal:Connect(handler)
			table.insert(undo, function() connection:Disconnect() end)
		end,
		Add = function(callback) table.insert(undo, callback) end,
		Clean = function()
			-- Newest first, like closing nested boxes.
			for index = #undo, 1, -1 do undo[index]() end
			table.clear(undo)
		end,
	}
end

return Scope
