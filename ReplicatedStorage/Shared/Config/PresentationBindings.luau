--!strict
-- The keys on a computer, shown small on the buttons they press. The map's own (WASD, Q and E, V) are in MapLandCamera;
-- the numbers 1 to 9 press the buttons of the open card.
return {
	People = Enum.KeyCode.Tab,
	Chat = Enum.KeyCode.C,
	You = Enum.KeyCode.R,
	-- The first and the second answer to what waits for one.
	Answer = Enum.KeyCode.F,
	Refuse = Enum.KeyCode.G,
	-- Closes what is open, like Esc.
	Close = Enum.KeyCode.X,
	EnableMouseLockOption = false,
	-- PluginSecurity place properties: apply in Studio Edit, not from a runtime Script.
	EnableDefaultVoice = false,
	VoiceUseAudioApi = Enum.AudioApiRollout.Disabled,
}
