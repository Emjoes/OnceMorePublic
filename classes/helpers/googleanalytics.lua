local settings = require "config.settings"

local GoogleAnalytics = {}

function GoogleAnalytics:send(data)
	if settings.DEBUG == 0 and settings.WEB_BUILD == 1 then
		local parts = {}
		for k, v in pairs(data) do
			table.insert(parts, tostring(k) .. "=" .. tostring(v))
		end
		local msg = table.concat(parts, ";")

		print("[GA] " .. msg)
	end
end

return GoogleAnalytics