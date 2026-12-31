-- Optional redstone output

local C = require("alchemy_constants")
local Redstone = {}

local OUTPUT_ON = 15
local OUTPUT_OFF = 0
local RETRY_EVERY = 20
local CHECK_EVERY = 10

function Redstone.new(options)
  options = options or {}
  local self = {}
  local component = options.component

  local state = {
    configured = false,
    address = nil,
    side = nil,
    desired = false,
    lastOutput = nil,
    retryWait = 0,
    checkCount = 0,
  }

  local function getComponent()
    if component ~= nil then
      return component
    end
    local ok, loaded = pcall(require, "component")
    if ok and loaded then
      component = loaded
      return component
    end
    return nil
  end

  local function listAddresses()
    local api = getComponent()
    if not api then
      return nil, "component API unavailable"
    end
    local ok, iterator, listError = pcall(function()
      return api.list("redstone", true)
    end)
    if not ok then
      return nil, tostring(iterator)
    end
    if iterator == nil then
      return nil, listError and tostring(listError)
        or "no redstone component list"
    end
    local addresses = {}
    local iteratorType = type(iterator)
    if iteratorType == "function" then
      for address in iterator do
        if type(address) == "string" then
          addresses[#addresses + 1] = address
        end
      end
    elseif iteratorType == "table" then
      for address in pairs(iterator) do
        if type(address) == "string" then
          addresses[#addresses + 1] = address
        end
      end
    else
      return nil, "unsupported component.list result"
    end
    table.sort(addresses)
    return addresses
  end

  local function resolveProxy()
    local api = getComponent()
    if not api then
      return nil
    end
    local ok, proxy = pcall(function()
      return api.proxy(state.address)
    end)
    if ok then
      return proxy
    end
    return nil
  end

  local function readCurrentOutput()
    local device = resolveProxy()
    if not device then
      return nil
    end
    local ok, value = pcall(function()
      return device.getOutput(state.side)
    end)
    if not ok or type(value) ~= "number" then
      return nil
    end
    return value
  end

  local function writeValue(value, force)
    if not state.configured then
      return true
    end
    if state.lastOutput == value then
      return true
    end
    if state.retryWait > 0 and not force then
      state.retryWait = state.retryWait - 1
      return false
    end

    local device = resolveProxy()
    local ok = false
    if device then
      ok = pcall(function()
        return device.setOutput(state.side, value)
      end)
    end
    if not ok then
      state.lastOutput = nil
      state.checkCount = 0
      state.retryWait = RETRY_EVERY
      return false
    end

    state.lastOutput = value
    state.retryWait = 0
    state.checkCount = 0
    return true
  end

  local function verifyActiveOutput()
    if not state.configured or not state.desired then
      return
    end
    if state.lastOutput ~= OUTPUT_ON then
      return
    end
    if readCurrentOutput() == OUTPUT_ON then
      return
    end
    state.lastOutput = nil
    state.retryWait = 0
    state.checkCount = 0
  end

  local function detach()
    if state.configured and state.lastOutput ~= OUTPUT_OFF then
      writeValue(OUTPUT_OFF, true)
    end
    state.configured = false
    state.address = nil
    state.side = nil
    state.desired = false
    state.lastOutput = nil
    state.retryWait = 0
    state.checkCount = 0
  end

  local function configure(cfg)
    cfg = cfg or {}
    detach()

    local address = cfg.redstoneAddress
    if type(address) ~= "string" or address == "" then
      return true
    end
    local side = cfg.redstoneSide
    if not C.isSide(side) then
      return false, "invalid redstone side"
    end

    state.configured = true
    state.address = address
    state.side = side
    state.desired = false
    state.lastOutput = nil
    state.retryWait = 0
    state.checkCount = 0
    writeValue(OUTPUT_OFF, true)
    return true
  end

  local function setActive(active)
    local wanted = active and true or false
    local changed = state.desired ~= wanted
    state.desired = wanted
    if not state.configured then
      return false
    end
    if state.desired and state.lastOutput == OUTPUT_ON
        and state.retryWait == 0 then
      state.checkCount = state.checkCount + 1
      if state.checkCount >= CHECK_EVERY then
        state.checkCount = 0
        verifyActiveOutput()
      end
    else
      state.checkCount = 0
    end
    return writeValue(
      state.desired and OUTPUT_ON or OUTPUT_OFF,
      changed
    )
  end

  local function off()
    state.desired = false
    if not state.configured then
      return true
    end
    return writeValue(OUTPUT_OFF, true)
  end

  self.listAddresses = function(_)
    return listAddresses()
  end
  self.configure = function(_, ...)
    return configure(...)
  end
  self.setActive = function(_, ...)
    return setActive(...)
  end
  self.off = function(_, ...)
    return off(...)
  end
  return self
end

return Redstone
