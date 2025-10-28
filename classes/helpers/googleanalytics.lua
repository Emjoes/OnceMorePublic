local settings = require "config.settings"

local GoogleAnalytics = {}

function GoogleAnalytics:send(data)
	if settings.WEB_BUILD == 1 then
		local parts = {}
		for k, v in pairs(data) do
			table.insert(parts, tostring(k) .. "=" .. tostring(v))
		end
		local msg = table.concat(parts, ";")

		if settings.DEBUG == 1 then
			msg = msg .. ";debug_mode=true"
		end

		print("[GA] " .. msg)
	end
end

return GoogleAnalytics