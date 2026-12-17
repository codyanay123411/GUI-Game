--!strict

local CommunicationsConfig = {}
CommunicationsConfig.DiplomaticMaxDistance = 2
CommunicationsConfig.HistoryLimit = 80
-- What a speaker is to the reader. Policy.Badge picks the highest one.
CommunicationsConfig.Badges = {
	Leader = { text = "Realm leader", color = Color3.fromRGB(240, 196, 84) },
	Liege = { text = "Your liege", color = Color3.fromRGB(236, 160, 104) },
	Council = { text = "Council", color = Color3.fromRGB(194, 168, 240) },
	Ally = { text = "Ally", color = Color3.fromRGB(128, 214, 160) },
	Vassal = { text = "Your vassal", color = Color3.fromRGB(140, 194, 236) },
}
CommunicationsConfig.Help = {
	waiting = "Everyone in this match can read this.",
	diplomatic = "Public chat. Rulers of nearby realms can read this.",
	council = "Private chat for a ruler and their vassals.",
	alliance = "Private chat for the rulers in this alliance.",
	direct = "Private chat with one neighbor. You must share a border.",
}
return CommunicationsConfig
