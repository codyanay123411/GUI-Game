--!strict

local CommunicationsConfig = {}
CommunicationsConfig.DiplomaticMaxDistance = 2
CommunicationsConfig.HistoryLimit = 80
CommunicationsConfig.Help = {
	diplomatic = "Public chat. Rulers of nearby realms can read this.",
	council = "Private chat for a ruler and their vassals.",
	alliance = "Private chat for the rulers in this alliance.",
	direct = "Private chat with one neighbor. You must share a border.",
}
return CommunicationsConfig
