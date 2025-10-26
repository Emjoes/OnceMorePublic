local ProFi = require "libraries.profi"

local Profiler = {}
Profiler.active = false
Profiler.startTime = 0
Profiler.logInterval = 5
Profiler.nextLog = 0
Profiler.memLogFile = nil
Profiler.reportFile = nil
Profiler._ts = nil

local function timestamp()
    return os.date("%Y-%m-%d--%H-%M-%S")
end

local function write_save(path, text)
    if love and love.filesystem then
        local prev = love.filesystem.read(path) or ""
        return pcall(function()
            love.filesystem.write(path, prev .. text)
        end)
    else
        local f, err = io.open(path, "a")
        if not f then return false, err end
        f:write(text)
        f:close()
        return true
    end
end

function Profiler:start(opts)
    if self.active then return end

    self._ts = timestamp()

    self.memLogFile = "logs/profiler_memlog_" .. self._ts .. ".txt"
    self.reportFile = "logs/profiler_report_" .. self._ts .. ".txt"

    local ok, err = pcall(function()
        if ProFi and ProFi.start then
            ProFi:start()
        else
            error("ProFi module does not have start()")
        end
    end)

    if not ok then
        write_save(self.memLogFile, string.format("[%s] ERROR starting ProFi: %s\n", self._ts, tostring(err)))
        return
    end

    self.active = true
    self.startTime = love and love.timer.getTime() or os.time()
    self.nextLog = self.startTime + self.logInterval
end

function Profiler:stopAndWriteReport(filename)
    if not self.active then
        return
    end

    filename = filename or self.reportFile
    filename = tostring(filename)

    local basename = filename:match("([^/\\]+)$") or filename
    basename = tostring(basename)

    local ok, err = pcall(function()
        if ProFi and ProFi.stop then
            ProFi:stop()
        end
    end)
    if not ok then
        write_save(self.memLogFile, string.format("[%s] ERROR stopping ProFi: %s\n", self._ts or timestamp(), tostring(err)))
    end

    local wrote = false
    if ProFi and ProFi.writeReport then
        local ok2, err2 = pcall(function()
            ProFi:writeReport(filename)
			wrote = true
        end)
	end

    self.active = false
end

function Profiler:update(dt)
    if not self.active then return end
    local now = love and love.timer.getTime() or os.time()
    if now >= self.nextLog then
        self:logMemorySnapshot()
        self.nextLog = now + self.logInterval
    end
end

Profiler._timers = {}

function Profiler:timeStart(name)
    self._timers[name] = love and love.timer.getTime() or os.time()
end

function Profiler:timeStop(name)
    local t0 = self._timers[name]
    if not t0 then return nil end
    local dt = (love and love.timer.getTime() or os.time()) - t0
    self._timers[name] = nil
    return dt
end

return Profiler