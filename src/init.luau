type SignalConnection = {
	Disconnect: (self: SignalConnection) -> (),
}
type WarpConnection = {
	Connected: boolean,
	Disconnect: (self: WarpConnection) -> (),
}

type SignalEvents = {
    Connect: (self: SignalEvents, fn: (...any) -> ()) -> SignalConnection,
    Once: (self: SignalEvents, fn: (...any) -> ()) -> SignalConnection,
    Fire: (self: SignalEvents, ...any) -> (),
    Wait: (self: SignalEvents) -> ...any,
    DisconnectAll: (self: SignalEvents) -> ()
}
type WarpEvents = {
    Connect: (self: WarpEvents, callback: (...any) -> ()) -> WarpConnection,
	Once: (self: WarpEvents, callback: (...any) -> ()) -> WarpConnection,
	Fire: (self: WarpEvents, ...any) -> (),
	Fires: (self: WarpEvents, ...any) -> (),
	Invoke: (self: WarpEvents, timeout: number?, player: Player, ...any) -> any,
}

type module = {
    Server: (id: string) -> WarpEvents,
    Client: (id: string) -> WarpEvents,
    --[[ 
        Waits until the Warp client is ready.
	    Use **only once on client** before calling any .Client() method.
    ]]
    awaitReady: () -> (),
    Signal: (id: string) -> SignalEvents
}

local Warp = require(script.Warp)
local Signal = require(script.Signal)

local module = {} :: module
local events = {}
local signals = {}

events.__index = events

function events:Connect(...)
    local Main = self.Server and Warp.Server() or Warp.Client()

    return Main.Connect(self.Id, ...)
end

function events:Once(...)
    local Main = self.Server and Warp.Server() or Warp.Client()

    return Main.Once(self.Id, ...)
end

function events:Fire(...)
    local Main = self.Server and Warp.Server() or Warp.Client()
    
    return Main.Fire(self.Id, ...)
end

function events:Fires(...)
    if self.Server then 
        return Warp.Server().Fires(self.Id, ...) 
    else 
        return Warp.Client().Fire(self.Id, ...)
    end
end

function events:Invoke(timeout, playerOrAny, ...)
    local Main = self.Server and Warp.Server() or Warp.Client()

    local response
    local count = 0

    while true do
        if self.Server then
            response = table.pack(Main.Invoke(self.Id, playerOrAny, timeout, ...)) -- player
        else
            response = table.pack(Main.Invoke(self.Id, timeout, playerOrAny, ...)) -- any
        end

        if table.unpack(response) ~= nil then
            break
        else
            if count == 10 then
                warn(`[Warp-Adapter]: Still yielding {self.Id}, make sure this event is connected on a server!`)
            end
            count += 1
            task.wait(1)
        end
    end

    return table.unpack(response)
end

function module.Server(id)
    local self = {
        Id = id,
        Server = true
    }

    setmetatable(self, events)
    Warp.Server().reg_namespaces({id})

    return self
end

function module.Client(id)
    local self = {
        Id = id,
        Server = false
    }

    setmetatable(self, events)

    return self
end

function module.Signal(id)
    if not signals[id] then
        signals[id] = Signal.new()
    end

    return signals[id]
end

module.awaitReady = Warp.Client().awaitReady

return module