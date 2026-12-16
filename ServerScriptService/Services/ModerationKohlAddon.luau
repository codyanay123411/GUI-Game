--!strict
-- Project addon only; no generated Kohl source changes.
return function(K)
	if K.IsServer then require(game:GetService("ServerScriptService").Services.ModerationService).Attach(K)
	elseif K.IsClient then
		local player = game:GetService("Players").LocalPlayer
		local controllers=player:WaitForChild("PlayerScripts"):WaitForChild("Controllers")
		local controller=require(controllers:WaitForChild("ModerationController"))
		require(controllers:WaitForChild("ObserverLog")).Attach(K)
		if not K._strategyReportClientCommand then
			K._strategyReportClientCommand=true
			local definition={name="report",group="Utility",description="Open a report form; reports do not automatically punish.",args={},run=function() end}
			K.Registry.registerCommand(K,definition)
			local previous=K.Auth.hasCommand
			K.Auth.hasCommand=function(userId,command)
				local current=if typeof(command)=="string" then K.Registry.commands[string.lower(command)] else command
				if current==definition then return if controller.CanSubmit() then 1 else false end
				return previous(userId,command)
			end
		end
		controller.Attach(K)
	end
end
