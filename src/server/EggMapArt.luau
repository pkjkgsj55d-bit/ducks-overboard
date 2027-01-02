--!nocheck
-- Preserve the public station module for existing server/tests.
return if getfenv().script then require(game:GetService("ReplicatedStorage").Shared.EggDesign) else require("../shared/EggDesign")
