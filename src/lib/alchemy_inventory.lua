-- OpenComputers inventory and Transposer access

local C = require("alchemy_constants")
local Inventory = {}

function Inventory.new(options)
  options = options or {}
  local self = {}
  local locale = options.locale
  local t = function(...)
    if locale then
      return locale:t(...)
    end
    return select(1, ...)
  end

  local function isCallable(value)
    local valueType = type(value)
    if valueType == "function" then
      return true
    end
    if valueType ~= "table" and valueType ~= "userdata" then
      return false
    end
    local ok, meta = pcall(getmetatable, value)
    return ok and type(meta) == "table" and meta.__call ~= nil
  end

  local function normalizeStack(stack, slot)
    if type(stack) ~= "table" then
      return nil, t("error_invalid_stack", { slot = slot })
    end
    local name = stack.name
    local damage = stack.damage
    local size = stack.size
    if type(name) ~= "string" or name == "" then
      return nil, t("error_invalid_stack", { slot = slot })
    end
    if type(damage) ~= "number"
        or damage % 1 ~= 0
        or damage < 0 then
      return nil, t("error_invalid_stack", { slot = slot })
    end
    if type(size) ~= "number" or size % 1 ~= 0 or size < 1 then
      return nil, t("error_invalid_stack", { slot = slot })
    end
    return {
      name = name,
      damage = damage,
      size = size,
    }
  end

  local function readSlots(size, getter)
    local stacks = {}
    for slot = 1, size do
      local ok, stack, err = pcall(getter, slot)
      if not ok then
        return nil, tostring(stack)
      end
      if stack == nil then
        if err ~= nil then
          return nil, tostring(err)
        end
      else
        local normalized, normalizeError = normalizeStack(stack, slot)
        if not normalized then
          return nil, normalizeError
        end
        stacks[slot] = normalized
      end
    end
    return stacks
  end

  local function readBatched(raw, size)
    if type(raw) ~= "table" then
      return nil, "invalid batched inventory result"
    end
    local zeroBased = raw[0] ~= nil
    local stacks = {}
    for key, value in pairs(raw) do
      if type(key) == "number" and key % 1 == 0 then
        local slot = zeroBased and key + 1 or key
        if slot >= 1 and slot <= size then
          if value ~= nil then
            if type(value) == "table" and next(value) == nil then
              stacks[slot] = nil
            else
              local normalized, normalizeError = normalizeStack(value, slot)
              if not normalized then
                return nil, normalizeError
              end
              stacks[slot] = normalized
            end
          end
        end
      end
    end
    return stacks
  end

  local function readAdapter(device, size)
    if not device or not isCallable(device.getStackInSlot) then
      return nil, t("error_no_inventory_reason")
    end
    if isCallable(device.getAllStacks) then
      local ok, raw = pcall(device.getAllStacks)
      if ok and type(raw) == "table" then
        local stacks = readBatched(raw, size)
        if stacks then
          return stacks
        end
      end
    end
    return readSlots(size, function(slot)
      return device.getStackInSlot(slot)
    end)
  end

  local function readTransposerSlot(device, side, slot)
    if not device or not isCallable(device.getStackInSlot) then
      return nil, t("error_no_inventory_reason")
    end
    local ok, stack, err = pcall(device.getStackInSlot, side, slot)
    if not ok then
      return nil, tostring(stack)
    end
    if stack == nil then
      if err ~= nil then
        return nil, tostring(err)
      end
      return nil
    end
    return normalizeStack(stack, slot)
  end

  local function readTransposerSide(device, side, size)
    if device
        and isCallable(device.getAllStacks) then
      local ok, iterator = pcall(device.getAllStacks, side)
      if ok and iterator ~= nil then
        local getAll = iterator.getAll
        if isCallable(getAll) then
          local okAll, raw = pcall(getAll, iterator)
          if okAll and type(raw) == "table" then
            local stacks = readBatched(raw, size)
            if stacks then
              return stacks
            end
          end
        end
      end
    end
    return readSlots(size, function(slot)
      return readTransposerSlot(device, side, slot)
    end)
  end

  local function getAdapterInfo(device)
    if not device
        or not isCallable(device.getInventorySize)
        or not isCallable(device.getInventoryName) then
      return nil, t("error_no_inventory_reason")
    end
    local okSize, size, sizeError = pcall(device.getInventorySize)
    if not okSize then
      return nil, tostring(size)
    end
    if type(size) ~= "number" or size % 1 ~= 0 or size < 1 then
      return nil, sizeError or t("error_no_inventory_reason")
    end
    local okName, name, nameError = pcall(device.getInventoryName)
    if not okName then
      return nil, tostring(name)
    end
    if type(name) ~= "string" then
      return nil, nameError or t("error_no_inventory_reason")
    end
    return {
      name = name,
      size = size,
    }
  end

  local function getTransposerSideInfo(device, side)
    if not device
        or not isCallable(device.getInventorySize)
        or not isCallable(device.getInventoryName) then
      return nil
    end
    local okSize, size = pcall(device.getInventorySize, side)
    if not okSize or type(size) ~= "number" or size % 1 ~= 0 or size < 1 then
      return nil
    end
    local okName, name = pcall(device.getInventoryName, side)
    if not okName or type(name) ~= "string" then
      return nil
    end
    return {
      name = name,
      size = size,
    }
  end

  local function transfer(device, fromSide, toSide, count, fromSlot, toSlot)
    if not device or not isCallable(device.transferItem) then
      return nil, t("error_no_inventory_reason")
    end
    local ok, moved, err = pcall(
      device.transferItem,
      fromSide,
      toSide,
      count,
      fromSlot,
      toSlot
    )
    if not ok then
      return nil, tostring(moved)
    end
    if type(moved) ~= "number" then
      return nil, tostring(err or t("error_transfer_failed_reason"))
    end
    return moved
  end

  local function findEmptySlot(stacks, size)
    for slot = 1, size do
      if stacks[slot] == nil then
        return slot
      end
    end
    return nil
  end

  local function readSource(source)
    if type(source) ~= "table" then
      return nil, t("error_no_inventory_reason")
    end
    if source.transport == C.TRANSPORT_TRANSPOSER then
      if type(source.side) ~= "number" then
        return nil, t("error_no_inventory_reason")
      end
      return readTransposerSide(source.device, source.side, source.size)
    end
    return readAdapter(source.device, source.size)
  end

  self.readAdapter = function(_, ...)
    return readAdapter(...)
  end
  self.readSource = function(_, ...)
    return readSource(...)
  end
  self.readTransposerSide = function(_, ...)
    return readTransposerSide(...)
  end
  self.readTransposerSlot = function(_, ...)
    return readTransposerSlot(...)
  end
  self.getAdapterInfo = function(_, ...)
    return getAdapterInfo(...)
  end
  self.getTransposerSideInfo = function(_, ...)
    return getTransposerSideInfo(...)
  end
  self.transfer = function(_, ...)
    return transfer(...)
  end
  self.findEmptySlot = function(_, ...)
    return findEmptySlot(...)
  end
  return self
end

return Inventory
