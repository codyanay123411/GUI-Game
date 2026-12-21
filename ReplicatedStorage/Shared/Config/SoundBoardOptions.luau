--!strict
-- Library sounds for the Studio sound board: options for the Director to pick from.
-- Every one is from a Roblox partner library (APM Music or Pro Sound Effects) on the Creator Store.
export type Option = { id: string, name: string, by: string }
export type Slot = { id: string, label: string, options: { Option } }
export type Section = { title: string, music: boolean, slots: { Slot } }
local sections: { Section } = {
	{ title = "Music", music = true, slots = {
		{ id = "music_calm", label = "Music: calm (lobby and peace)", options = {
			{ id = "1842337899", name = "Silent Witness", by = "APM Music" },
			{ id = "9038328823", name = "She Was a Great Leader (B)", by = "APM Music" },
			{ id = "9039607235", name = "Tiny Ripples in the River", by = "APM Music" },
			{ id = "1842083236", name = "Cinematic Texture Toolkit (g)", by = "APM Music" },
		} },
		{ id = "music_war", label = "Music: war", options = {
			{ id = "1842337884", name = "State of War", by = "APM Music" },
			{ id = "1842337326", name = "Might of Arms (a)", by = "APM Music" },
			{ id = "9046497002", name = "The final Battle", by = "APM Music" },
			{ id = "1839417412", name = "Empire At War", by = "APM Music" },
		} },
		{ id = "music_final", label = "Music: final minutes", options = {
			{ id = "9046503137", name = "Imminent Closure", by = "APM Music" },
			{ id = "1848118016", name = "Assassination Plot A", by = "APM Music" },
			{ id = "9041879299", name = "Territory Conquest Alternate 2", by = "APM Music" },
			{ id = "86457708563986", name = "Cinematic Tension 10 A", by = "APM Music" },
		} },
	} },
	{ title = "Match start and end", music = false, slots = {
		{ id = "match_start", label = "Match starts", options = {
			{ id = "1837950851", name = "Battle Approach Sting", by = "APM Music" },
			{ id = "1846902357", name = "Showdown At The Docks 19", by = "APM Music" },
			{ id = "1835295052", name = "Forging The Army StingA", by = "APM Music" },
			{ id = "1841717931", name = "Immortal Conquest (sting)", by = "APM Music" },
		} },
		{ id = "victory", label = "Victory", options = {
			{ id = "9043656146", name = "Olympic Victory - Sting", by = "APM Music" },
			{ id = "9043656149", name = "Olympic Victory - Sting Alt", by = "APM Music" },
			{ id = "1836473422", name = "Victory Fanfare Sting", by = "APM Music" },
		} },
		{ id = "defeat", label = "Defeat (someone else wins)", options = {
			{ id = "9043163620", name = "Sorrowful Reflection Sting B", by = "APM Music" },
			{ id = "115055593775910", name = "Downfall StingB", by = "APM Music" },
			{ id = "1837953706", name = "A Troubled Victory Sting", by = "APM Music" },
		} },
		{ id = "bell_toll", label = "Land needed to win drops (bell)", options = {
			{ id = "9113804401", name = "Church Bell Soft Hits 2", by = "Pro Sound Effects" },
			{ id = "9113804421", name = "Church Bell Soft Hits 1", by = "Pro Sound Effects" },
			{ id = "9113804171", name = "Church Bell Single Hits 4", by = "Pro Sound Effects" },
		} },
	} },
	{ title = "Battle", music = false, slots = {
		{ id = "war_horn", label = "War declared on you (horn)", options = {
			{ id = "9114821405", name = "Horn Blow 15", by = "Pro Sound Effects" },
			{ id = "9114822221", name = "Horn Blow Long Bursts 3", by = "Pro Sound Effects" },
			{ id = "9114820307", name = "Horn Blow 6", by = "Pro Sound Effects" },
			{ id = "9125544480", name = "Big Deep Horn Swell", by = "Pro Sound Effects" },
		} },
		{ id = "war_drum_hit", label = "You declare war / final five minutes (drum)", options = {
			{ id = "9113343286", name = "Bass Drum Various Hits 3", by = "Pro Sound Effects" },
			{ id = "9113343212", name = "Bass Drum Various Hits 1", by = "Pro Sound Effects" },
			{ id = "9125514674", name = "Tom Tom Single Hits", by = "Pro Sound Effects" },
		} },
		{ id = "battle_clash", label = "Battle joined (clash)", options = {
			{ id = "9119072660", name = "Shield Clang Metal Sword 1", by = "Pro Sound Effects" },
			{ id = "9119072674", name = "Shield Clang Metal Sword 2", by = "Pro Sound Effects" },
			{ id = "9116460113", name = "Manacles Metal Clangs 3", by = "Pro Sound Effects" },
		} },
		{ id = "battle_won", label = "You win a battle", options = {
			{ id = "1846901578", name = "Bigger Than Big 9", by = "APM Music" },
			{ id = "9043511963", name = "Run Forth (sting b)", by = "APM Music" },
			{ id = "1846901535", name = "A Beat Away 43", by = "APM Music" },
		} },
		{ id = "battle_lost", label = "You lose a battle or a province", options = {
			{ id = "1846902250", name = "Showdown At The Docks 18", by = "APM Music" },
			{ id = "1846902255", name = "Showdown At The Docks 17", by = "APM Music" },
			{ id = "1846887174", name = "Showdown At The Docks 21", by = "APM Music" },
		} },
		{ id = "battle_distant", label = "Battle going on (distant, under the map)", options = {
			{ id = "9114010740", name = "Crowd Fight 4", by = "Pro Sound Effects" },
			{ id = "9114010861", name = "Crowd Fight 1", by = "Pro Sound Effects" },
			{ id = "9114526505", name = "Foreign Crowd Yelling 2", by = "Pro Sound Effects" },
			{ id = "9114010953", name = "Crowd Fight 2", by = "Pro Sound Effects" },
		} },
	} },
	{ title = "Politics", music = false, slots = {
		{ id = "title_gained", label = "New title or rank", options = {
			{ id = "1845415163", name = "Heraldic Bugle", by = "APM Music" },
			{ id = "9042409054", name = "Day Of The Election Sting 2", by = "APM Music" },
			{ id = "1845349688", name = "Trumpet Call", by = "APM Music" },
		} },
		{ id = "betrayal", label = "Betrayal", options = {
			{ id = "1846901659", name = "Stab OL", by = "APM Music" },
			{ id = "9039690457", name = "Brassy Fat Throb (Atonal Tail)", by = "APM Music" },
			{ id = "113677207252764", name = "Brooding Skies - Sting", by = "APM Music" },
		} },
		{ id = "cheer", label = "A vassal swears / alliance made (cheer)", options = {
			{ id = "9114360476", name = "Excited Foreign Crowd 2", by = "Pro Sound Effects" },
			{ id = "9114360647", name = "Excited Foreign Crowd 5", by = "Pro Sound Effects" },
			{ id = "9114013719", name = "Crowd Scream 1", by = "Pro Sound Effects" },
			{ id = "9114015739", name = "Crowd Yell 2", by = "Pro Sound Effects" },
		} },
		{ id = "gavel_or_small_bell", label = "Council vote called", options = {
			{ id = "9125573849", name = "Gavel Single Impact", by = "Pro Sound Effects" },
			{ id = "9125574353", name = "Gavel Triple Impact", by = "Pro Sound Effects" },
			{ id = "9114559389", name = "Gavel Big Reverberant 5", by = "Pro Sound Effects" },
		} },
	} },
	{ title = "Map and interface", music = false, slots = {
		{ id = "hooves", label = "Ruler rides out (the libraries have no real horse)", options = {
			{ id = "9120986406", name = "Hooves Tapping 5", by = "Pro Sound Effects" },
			{ id = "9120986720", name = "Hooves Tapping 9", by = "Pro Sound Effects" },
			{ id = "9120986088", name = "Hooves Tapping 3", by = "Pro Sound Effects" },
		} },
		{ id = "ship_oars_or_sail", label = "Ruler sails", options = {
			{ id = "9117132260", name = "Oar Hitting Boat 3", by = "Pro Sound Effects" },
			{ id = "9126282061", name = "Wood Strain Creaking", by = "Pro Sound Effects" },
			{ id = "9113467572", name = "Boat Slide 1", by = "Pro Sound Effects" },
		} },
		{ id = "hammer_build", label = "Building started", options = {
			{ id = "9114753855", name = "Hammer Hits Wood 4", by = "Pro Sound Effects" },
			{ id = "9114756004", name = "Hammer Nail Into Wood 7", by = "Pro Sound Effects" },
			{ id = "9114755635", name = "Hammer Nail Into Wood 1", by = "Pro Sound Effects" },
		} },
		{ id = "coins", label = "Land bought / gold", options = {
			{ id = "9113849492", name = "Coins Jingle 6", by = "Pro Sound Effects" },
			{ id = "9113849651", name = "Coin Throws 3", by = "Pro Sound Effects" },
			{ id = "9113849731", name = "Coin Throws 2", by = "Pro Sound Effects" },
		} },
		{ id = "seal_stamp", label = "Confirm (seal)", options = {
			{ id = "9114026231", name = "Stamp Big Impact 4", by = "Pro Sound Effects" },
			{ id = "9114026047", name = "Stamp Big Impact 2", by = "Pro Sound Effects" },
			{ id = "9118833449", name = "Leather Book Close 3", by = "Pro Sound Effects" },
		} },
		{ id = "parchment", label = "Panel opens (page)", options = {
			{ id = "9118835802", name = "Book Open Turn Pages 7", by = "Pro Sound Effects" },
			{ id = "9118835637", name = "Book Open Turn Pages 5", by = "Pro Sound Effects" },
			{ id = "9118835414", name = "Book Open Turn Pages 2", by = "Pro Sound Effects" },
		} },
	} },
	{ title = "Ambience", music = true, slots = {
		{ id = "amb_wind", label = "Zoomed far out (wind)", options = {
			{ id = "9114057128", name = "Desert Wind Light Gusts 2", by = "Pro Sound Effects" },
			{ id = "9116258071", name = "Wind Through Trees 1", by = "Pro Sound Effects" },
			{ id = "9114057104", name = "Desert Wind Light Gusts 1", by = "Pro Sound Effects" },
		} },
		{ id = "amb_birds_country", label = "Close over peaceful land (birds)", options = {
			{ id = "9112832297", name = "Mountain Birds 2", by = "Pro Sound Effects" },
			{ id = "9116971178", name = "Morning Forest Birds 3", by = "Pro Sound Effects" },
			{ id = "9118752742", name = "Rural Daytime Birds 1", by = "Pro Sound Effects" },
			{ id = "9112832288", name = "Mountain Birds 1", by = "Pro Sound Effects" },
		} },
		{ id = "amb_sea", label = "Over the sea", options = {
			{ id = "9119677305", name = "Surf On Beach 4", by = "Pro Sound Effects" },
			{ id = "9125394114", name = "Big Surf Wave Impact (1)", by = "Pro Sound Effects" },
			{ id = "9125394480", name = "Big Surf Wave Impact (2)", by = "Pro Sound Effects" },
		} },
		{ id = "amb_village", label = "Close over a town", options = {
			{ id = "9117039598", name = "Murmur Walla 4", by = "Pro Sound Effects" },
			{ id = "9117039328", name = "Murmur Walla 8", by = "Pro Sound Effects" },
			{ id = "9114012248", name = "Crowd Murmur 1", by = "Pro Sound Effects" },
		} },
	} },
}
return sections
