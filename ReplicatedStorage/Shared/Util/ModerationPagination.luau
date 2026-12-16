--!strict
-- Presentation-only batching. Storage cursors/permissions stay on the server.
local Pagination = {}
Pagination.PageSize = 100
Pagination.BatchLimit = 8 -- Per automatic fill; sparse searches require explicit Continue.

function Pagination.Create(kind: string): any
	local self: any = { rows = {}, buffer = {}, seen = {}, cursor = nil, finished = false, number = 1 }
	function self.Accept(result)
		for _, record in result.rows do
			local id = if kind == "Players" then record.userId else record.id
			if not self.seen[id] then
				self.seen[id] = true
				table.insert(self.buffer, record)
			end
		end
		self.cursor = result.next
		self.finished = result.next == nil
		self.Drain()
	end
	function self.Drain()
		while #self.rows < Pagination.PageSize and #self.buffer > 0 do
			table.insert(self.rows, table.remove(self.buffer, 1))
		end
	end
	function self.HasNext(): boolean
		return #self.rows == Pagination.PageSize and #self.buffer > 0
	end
	function self.NeedsRead(): boolean
		return not self.finished and not self.HasNext()
	end
	function self.Advance()
		assert(self.HasNext(), "No confirmed next page")
		self.rows = {};self.number += 1;self.Drain()
	end
	return self
end
return Pagination
