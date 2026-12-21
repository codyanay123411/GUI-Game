--!strict
-- Which recording each game event plays, and how loud, how often and how important it is.
-- Library sounds are from Roblox's partner libraries (APM Music, Pro Sound Effects), chosen by vote on 2026-12-20.
-- Volumes are set from each file's measured peak, so "quiet", "medium" and "big" mean the same for every sound.
export type Event = {
	label: string,
	group: string, -- Interface or Effects
	rank: number, -- 1 quiet, 2 medium, 3 big
	gap: number, -- least seconds between two plays
	volume: number,
	ids: { string },
	regions: { { number } }?, -- parts of the file to play, in seconds; each part is one variant
	pitch: number?, -- how far each play may drift, as a share of the speed
	speed: number?,
	notice: boolean?, -- silenced by the server-wide "Notification Sounds" setting
}
export type Bed = { id: string, volume: number, overlap: number? }

-- Our own small interface sounds, made from code: one file, each sound a part of it.
-- Empty until that file is uploaded; an empty id plays nothing.
local MADE_ID = ""
local function made(...: { number }): ({ string }, { { number } })
	return if MADE_ID ~= "" then { MADE_ID } else {}, { ... }
end
local clickIds, clickParts = made({ 0.1, 0.16 }, { 0.5, 0.56 }, { 0.9, 0.96 }, { 1.3, 1.36 })
local selectIds, selectParts = made({ 1.7, 1.77 }, { 2.11, 2.18 }, { 2.52, 2.59 })
local knockIds, knockParts = made({ 2.93, 3.06 })
local chimeIds, chimeParts = made({ 3.4, 4.3 })
local offerIds, offerParts = made({ 4.65, 5.85 })
local doneIds, doneParts = made({ 6.2, 7.2 })

local Catalog = {}
Catalog.MadeId = MADE_ID
Catalog.Defaults = { music = 0.6, effects = 0.8, interface = 0.7, muted = false }
-- Phone speakers: music and ambience start lower, and fewer sounds play at once.
Catalog.PhoneQuiet = 0.7
Catalog.Voices = { phone = 4, other = 8 }
Catalog.MusicVolume = 0.3
-- Silence between calm tracks, with only ambience underneath.
Catalog.CalmGap = NumberRange.new(30, 60)
Catalog.Music = {
	Calm = { "9039607235" }, -- Tiny Ripples in the River
	War = { "1839417412" }, -- Empire At War
	Final = { "9046503137" }, -- Imminent Closure
} :: { [string]: { string } }
Catalog.Ambience = {
	Wind = { id = "9114057104", volume = 0.5 }, -- Desert Wind Light Gusts 1
	Birds = { id = "9118752742", volume = 0.4 }, -- Rural Daytime Birds 1
	Sea = { id = "9119677305", volume = 0.5, overlap = 3 }, -- Surf On Beach 4; fades at both ends
	Village = { id = "9117039598", volume = 0.3 }, -- Murmur Walla 4
	Battle = { id = "9114010953", volume = 0.6 }, -- Crowd Fight 2
} :: { [string]: Bed }

local PAGE, SEAL, DRUM, LOST, GAVEL = "9118835637", "9114026047", "9113343212", "1846902250", "9125574353"
Catalog.Events = {
	-- Interface
	Click = { label = "Button press", group = "Interface", rank = 1, gap = 0.06, volume = 0.35, ids = clickIds, regions = clickParts, pitch = 0.05 },
	Select = { label = "Select a province", group = "Interface", rank = 1, gap = 0.08, volume = 0.3, ids = selectIds, regions = selectParts, pitch = 0.05 },
	Open = { label = "Panel opens", group = "Interface", rank = 1, gap = 0.15, volume = 0.6, ids = { PAGE }, regions = { { 0.7, 1.38 } }, pitch = 0.08 },
	Close = { label = "Panel closes", group = "Interface", rank = 1, gap = 0.15, volume = 0.4, ids = { PAGE }, regions = { { 0.7, 1.38 } }, pitch = 0.06, speed = 0.85 },
	Confirm = { label = "Confirm (seal)", group = "Interface", rank = 2, gap = 0.3, volume = 1.6, ids = { SEAL }, pitch = 0.04 },
	Refuse = { label = "Refused action", group = "Interface", rank = 1, gap = 0.4, volume = 0.35, ids = knockIds, regions = knockParts, pitch = 0.04, notice = true },
	Message = { label = "Message received", group = "Interface", rank = 1, gap = 5, volume = 0.25, ids = chimeIds, regions = chimeParts, pitch = 0.03, notice = true },
	Offer = { label = "Offer arrives / ally asks for help", group = "Interface", rank = 2, gap = 2, volume = 0.45, ids = offerIds, regions = offerParts, notice = true },
	Notice = { label = "Small notice", group = "Interface", rank = 1, gap = 3, volume = 0.2, ids = chimeIds, regions = chimeParts, speed = 0.8, notice = true },
	-- Map
	RideOut = { label = "Ruler rides out", group = "Effects", rank = 1, gap = 1.5, volume = 1.15, ids = { "9120986406" }, regions = { { 0, 2.2 } }, pitch = 0.05 },
	SailOut = { label = "Ruler sails", group = "Effects", rank = 1, gap = 1.5, volume = 0.42, ids = { "9126282061" }, regions = { { 0.5, 3 } }, pitch = 0.05 },
	BuildStart = { label = "Building started", group = "Effects", rank = 1, gap = 1, volume = 0.25, ids = { "9114753855" }, regions = { { 0.25, 1.75 }, { 1.38, 3 } }, pitch = 0.05 },
	BuildDone = { label = "Building finished", group = "Effects", rank = 2, gap = 2, volume = 0.45, ids = doneIds, regions = doneParts },
	Land = { label = "Land bought or given", group = "Effects", rank = 2, gap = 2, volume = 0.6, ids = { "9113849651" }, pitch = 0.04 },
	-- Battle
	WarDeclare = { label = "You declare war", group = "Effects", rank = 2, gap = 2, volume = 0.9, ids = { DRUM }, regions = { { 0.05, 0.58 }, { 0.55, 1.08 } }, pitch = 0.04 },
	WarOnYou = { label = "War declared on you", group = "Effects", rank = 3, gap = 20, volume = 2.7, ids = { "9125544480" }, regions = { { 1.3, 7 } } },
	Clash = { label = "Battle joined", group = "Effects", rank = 2, gap = 2, volume = 0.45, ids = { "9119072674" }, pitch = 0.06 },
	BattleWon = { label = "You win a battle", group = "Effects", rank = 3, gap = 20, volume = 0.76, ids = { "1846901535" } },
	BattleLost = { label = "You lose a battle or a province", group = "Effects", rank = 2, gap = 4, volume = 0.48, ids = { LOST } },
	Beaten = { label = "Your last land is taken", group = "Effects", rank = 3, gap = 20, volume = 0.75, ids = { LOST }, speed = 0.88 },
	-- Politics
	Title = { label = "New title or rank", group = "Effects", rank = 3, gap = 20, volume = 1.25, ids = { "1845415163" } },
	Cheer = { label = "A vassal swears / alliance made", group = "Effects", rank = 2, gap = 4, volume = 1.3, ids = { "9114360647" }, regions = { { 0.1, 3.9 } } },
	Oath = { label = "You swear to a liege", group = "Effects", rank = 2, gap = 4, volume = 1.6, ids = { SEAL }, speed = 0.9 },
	Betrayal = { label = "Betrayal", group = "Effects", rank = 3, gap = 20, volume = 1.6, ids = { "113677207252764" } },
	PactEnded = { label = "Alliance or pact ended", group = "Effects", rank = 1, gap = 4, volume = 0.5, ids = { PAGE }, regions = { { 0.7, 1.38 } }, speed = 0.75 },
	VoteCalled = { label = "Council vote called", group = "Effects", rank = 2, gap = 4, volume = 1.2, ids = { GAVEL } },
	VoteResult = { label = "Council vote result", group = "Effects", rank = 1, gap = 4, volume = 0.7, ids = { GAVEL }, regions = { { 0, 0.4 } } },
	-- Match
	MatchStart = { label = "Match starts", group = "Effects", rank = 3, gap = 20, volume = 0.78, ids = { "1846902357" } },
	Bell = { label = "Land needed to win drops", group = "Effects", rank = 2, gap = 5, volume = 1.6, ids = { "9113804171" } },
	FinalFive = { label = "Final five minutes", group = "Effects", rank = 3, gap = 20, volume = 1.5, ids = { DRUM }, regions = { { 0.05, 0.55 } }, speed = 0.8 },
	Victory = { label = "Victory", group = "Effects", rank = 3, gap = 20, volume = 0.85, ids = { "9043656149" } },
	Defeat = { label = "Defeat (someone else wins)", group = "Effects", rank = 3, gap = 20, volume = 0.5, ids = { "1837953706" } },
} :: { [string]: Event }
-- The order the sound check walks through.
Catalog.Order = { "Click", "Select", "Open", "Close", "Confirm", "Refuse", "Message", "Offer", "Notice", "RideOut", "SailOut", "BuildStart", "BuildDone", "Land",
	"WarDeclare", "WarOnYou", "Clash", "BattleWon", "BattleLost", "Beaten", "Title", "Cheer", "Oath", "Betrayal", "PactEnded", "VoteCalled", "VoteResult",
	"MatchStart", "Bell", "FinalFive", "Victory", "Defeat" }
return Catalog
