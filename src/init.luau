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
    return self.Main.Connect(self.Id, ...)
end

function events:Once(...)
    return self.Main.Once(self.Id, ...)
end

function events:Fire(...)
    return self.Main.Fire(self.Id, ...)
end

function events:Invoke(timeout, player, ...)
    return self.Main.Invoke(self.Id, player, timeout, ...)
end

function module.Server(id)
    local self = {
        Id = id,
        Main = Warp.Server()
    }

    setmetatable(self, events)

    return self
end

function module.Client(id)
    local self = {
        Id = id,
        Main = Warp.Client()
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