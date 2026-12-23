local AsyncHttp = {}

-- 宿主 HttpRequest 没有取消句柄。业务超时或热重载后都保留原生在途槽，直到回调或僵死期限。
local transport = rawget(_G, 'MuAiHttpTransport')
if transport == nil then
    transport = { flights = {} }
    rawset(_G, 'MuAiHttpTransport', transport)
end
local pollInterval, timeout, maxBytes, maxFlights, maxPending = 250, 15000, 65536, 6, 8
local flightStaleTtl = 120000

local function elapsed(later, earlier)
    local delta = later - earlier
    -- 32 位毫秒计数回绕时，原始时间差可能是负数。
    return delta >= 0 and delta or delta % 4294967296
end

local function parseUrl(url)
    if type(url) ~= 'string' or url:find('[%c%s]') then return end
    local authority, path = url:match('^https://([^/]+)(/.*)$')
    if authority == nil or not path:match('^/[%w%._~:/%-%?=&%%]*$') then return end
    local host, port = authority:match('^([%w%.%-]+):(%d+)$')
    if host == nil and authority:match('^[%w%.%-]+$') then host, port = authority, 443 end
    port = tonumber(port)
    if host == nil or port == nil or port < 1 or port > 65535 then return end
    return host, port, path
end

local function start(url, host, port, path)
    local flight = { startedAt = Now() }
    transport.flights[url] = flight
    -- 原生回调只持有这个小记录，业务 owner 超时或被替换后可立即回收。
    local function finish(body, err, status)
        if flight.done then return end
        if transport.flights[url] == flight then transport.flights[url] = nil end
        flight.done, flight.completedAt, flight.status = true, Now(), tonumber(status)
        if flight.retired then return end
        if err ~= nil then
            flight.err = tostring(err):sub(1, 512)
        elseif flight.status == nil or flight.status < 200 or flight.status >= 300 then
            flight.err = 'HTTP status ' .. tostring(status)
        elseif type(body) ~= 'string' or #body == 0 then
            flight.err = 'empty response'
        elseif #body > maxBytes then
            flight.err = 'response exceeds size limit'
        else
            flight.body = body
        end
    end
    local separator = path:find('?', 1, true) and '&' or '?'
    local ok, result = pcall(HttpRequest, {
        host = host, port = port, path = path .. separator .. 't=' .. tostring(os.time()),
        method = 'GET', https = true, headers = { Connection = 'close' },
        onsuccess = function(body, _, status) finish(body, nil, status) end,
        onfailure = function(err, _, status) finish(nil, err or 'HTTP request failed', status) end,
    })
    if not ok or result == false then finish(nil, ok and 'HTTP request was not accepted' or result) end
    return flight
end

AsyncHttp.init = function(M)
    if type(M.CloseWebRequests) == 'function' then M.CloseWebRequests() end
    -- 上一任实例（热重载前）留在全局表里的在途请求：宿主回调可能永远不来，
    -- 按 URL 留着会挡住本实例对同地址的请求，直到 120s 僵死期限，表现为“重载也报超时”。
    for url, flight in pairs(transport.flights) do
        flight.retired, flight.body = true, nil
        transport.flights[url] = nil
    end
    local pending, lastPollAt, closed = {}, nil, false

    M.WebRequestAsync = function(key, url, callback)
        local host, port, path = parseUrl(url)
        if closed then return false, 'HTTP owner is closed' end
        if type(key) ~= 'string' or key == '' or type(callback) ~= 'function' or host == nil then
            return false, 'invalid HTTP request'
        end
        local current = pending[key]
        if current ~= nil then
            if current.url ~= url then return false, 'request key already uses another URL' end
            current.callback = callback
            return true
        end
        if type(HttpRequest) ~= 'function' then return false, 'host asynchronous HttpRequest is unavailable' end
        local count = 0
        for _ in pairs(pending) do count = count + 1 end
        if count >= maxPending then return false, 'HTTP request queue is full' end
        pending[key] = { key = key, url = url, host = host, port = port, path = path,
            queuedAt = Now(), callback = callback }
        return true
    end

    M.CloseWebRequests = function()
        closed = true
        for key, request in pairs(pending) do
            if request.flight then
                request.flight.retired, request.flight.body = true, nil
            end
            request.callback = nil
            pending[key] = nil
        end
    end

    M.PollWebRequests = function()
        if closed or (next(pending) == nil and next(transport.flights) == nil) then return end
        local now = Now()
        if lastPollAt ~= nil and elapsed(now, lastPollAt) < pollInterval then return end
        lastPollAt = now
        for url, flight in pairs(transport.flights) do
            if not flight.done and elapsed(now, flight.startedAt) >= flightStaleTtl then
                flight.retired = true
                transport.flights[url] = nil
            end
        end
        if next(pending) == nil then return end
        local finished = {}
        for key, request in pairs(pending) do
            local flight = request.flight
            -- 计时从“真正发出”算起：请求可能先排队等宿主槽位，从入队算会把等待时间也算进 15s。
            local since = flight ~= nil and flight.startedAt or request.queuedAt
            if flight and flight.done and elapsed(flight.completedAt, since) < timeout then
                pending[key] = nil
                finished[#finished + 1] = { request = request, body = flight.body, err = flight.err }
                flight.body = nil
            elseif elapsed(now, since) >= timeout then
                pending[key] = nil
                if flight then flight.retired, flight.body = true, nil end
                finished[#finished + 1] = { request = request, err = 'HTTP request timed out' }
            elseif flight == nil and transport.flights[request.url] == nil then
                local count = 0
                for _ in pairs(transport.flights) do count = count + 1 end
                if count < maxFlights then
                    request.flight = start(request.url, request.host, request.port, request.path)
                end
            end
        end
        for _, result in ipairs(finished) do
            local callback = result.request.callback
            result.request.callback = nil
            -- 回调可能关闭旧 owner，剩余结果只交给仍有效的实例。
            if not closed then
                M.DiagnosticCall('HTTP', '处理后台请求结果', function()
                    callback(result.body, result.err)
                end, { request = result.request.key })
            end
        end
    end
end

return AsyncHttp
