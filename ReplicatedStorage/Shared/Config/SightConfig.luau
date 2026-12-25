--!strict
-- Fog of war: how far each thing sees. Every distance is a share of a province's usual width on the map being played
-- (`provinceSize`), so a new map needs nothing here. On the Vale a province is 103 map units.
return {
	-- Past the border of a realm's land: 60 on the Vale.
	Land = 0.58,
	-- Around a ruler, an army or a ship: 120 on the Vale.
	Figure = 1.16,
	-- Added to a castle's own province, by castle level.
	Castle = { 0, 0, 0.15, 0.19, 0.24 },
	-- How wide the soft edge of the fog is. Its middle is where things come into view.
	Soft = 0.35,
	-- Something is sent to a player this far outside their view, inside the soft edge, so it can fade in.
	Send = 0.2,
	-- It must be a little farther out before it fades away or is taken back again.
	Hold = 0.08,
	-- How often the server looks again.
	Seconds = 0.25,
}
