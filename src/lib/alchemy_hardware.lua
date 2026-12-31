-- Component discovery and runtime session resolution

local C = require("alchemy_constants")
local Hardware = {}

function Hardware.new(options)
  options = options or {}
  local self = {}
  local component = options.component or require("component")
  local inventory = options.inventory
  local locale = options.locale

  local t = function(...)
    return locale:t(...)
  end

  local function isComputerInventoryName(name)
    return type(name) == "string"
      and name:sub(1, #C.COMPUTER_INVENTORY_PREFIX) == C.COMPUTER_INVENTORY_PREFIX
  end

  local function addressesOf(kind)
    local ok, iterator, listError = pcall(component.list, kind, true)
    if not ok then
      return nil, tostring(iterator)
    end
    if iterator == nil then
      return nil, listError and tostring(listError) or t("error_no_inventory_reason")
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

  local function listTransposerAddresses()
    return addressesOf("transposer")
  end

  local function proxyComponent(address)
    if type(address) ~= "string" or address == "" then
      return nil
    end
    local ok, device = pcall(component.proxy, address)
    if ok then
      return device
    end
    return nil
  end

  local function listTransposerSides(address)
    local device = proxyComponent(address)
    if not device then
      return nil, t("config_error_transposer_access", {
        address = tostring(address),
      })
    end
    local sides = {}
    for _, side in ipairs(C.SIDE_ORDER) do
      local info = inventory:getTransposerSideInfo(device, side)
      local isTableName = info ~= nil
        and C.TABLE_INVENTORY_NAMES[info.name] == true
      sides[side + 1] = {
        side = side,
        hasInventory = info ~= nil,
        name = info and info.name or nil,
        size = info and info.size or nil,
        isComputer = info ~= nil and isComputerInventoryName(info.name),
        isAltar = info ~= nil
          and C.ALTAR_INVENTORY_NAMES[info.name] == true
          and info.size == C.ALTAR_SIZE,
        isTable = info ~= nil
          and isTableName
          and info.size == C.TABLE_SIZE,
      }
    end
    return sides
  end

  local function listInventoryComponents()
    local addresses, listError = addressesOf("inventory")
    if not addresses then
      return nil, t("config_error_inventory_access", {
        reason = listError,
      })
    end
    local result = {
      all = {},
      tables = {},
      inputs = {},
    }
    for _, address in ipairs(addresses) do
      local device = proxyComponent(address)
      if not device then
        return nil, t("config_error_inventory_access", {
          reason = address,
        })
      end
      local info, infoError = inventory:getAdapterInfo(device)
      if not info then
        return nil, t("config_error_inventory_access", {
          reason = infoError,
        })
      end
      local isTableName = C.TABLE_INVENTORY_NAMES[info.name] == true
      local isAltarName = C.ALTAR_INVENTORY_NAMES[info.name] == true
      local entry = {
        address = address,
        device = device,
        name = info.name,
        size = info.size,
        isTable = isTableName and info.size == C.TABLE_SIZE,
        isTableName = isTableName,
      }
      result.all[#result.all + 1] = entry
      if entry.isTable then
        result.tables[#result.tables + 1] = entry
      elseif not isTableName and not isAltarName then
        result.inputs[#result.inputs + 1] = entry
      end
    end
    return result
  end

  local function listTransposers()
    local addresses, listError = listTransposerAddresses()
    if not addresses then
      return nil, listError
    end
    local result = {}
    for _, address in ipairs(addresses) do
      local device = proxyComponent(address)
      if not device then
        return nil, t("config_error_transposer_access", {
          address = tostring(address),
        })
      end
      local sides, sidesError = listTransposerSides(address)
      if not sides then
        return nil, sidesError
      end
      result[#result + 1] = {
        address = address,
        device = device,
        sides = sides,
      }
    end
    return result
  end

  local function transposerSource(entry, info)
    return {
      transport = C.TRANSPORT_TRANSPOSER,
      address = entry.address,
      device = entry.device,
      side = info.side,
      size = info.size,
      name = info.name,
    }
  end

  local function adapterSource(entry)
    return {
      transport = C.TRANSPORT_ADAPTER,
      address = entry.address,
      device = entry.device,
      size = entry.size,
      name = entry.name,
    }
  end

  local function resolveInternal(config)
    config = config or {}
    local transposers, transposersError = listTransposers()
    if not transposers then
      return nil, transposersError
    end

    local altars = {}
    for _, entry in ipairs(transposers) do
      for _, info in ipairs(entry.sides) do
        if info.isAltar then
          altars[#altars + 1] = {
            entry = entry,
            info = info,
          }
        end
      end
    end
    if #altars == 0 then
      return nil, t("config_error_altar_not_found")
    end
    if #altars > 1 then
      return nil, t("config_error_altar_multiple")
    end

    local selected = altars[1].entry
    local altarInfo = altars[1].info
    local altarSide = altarInfo.side
    local transposerAddress = selected.address
    local device = selected.device
    local sides = selected.sides

    local inventories, inventoryError = listInventoryComponents()
    if not inventories then
      return nil, inventoryError
    end

    local transposerTables = {}
    for _, entry in ipairs(transposers) do
      for _, info in ipairs(entry.sides) do
        if info.isTable then
          transposerTables[#transposerTables + 1] = {
            entry = entry,
            info = info,
          }
        end
      end
    end
    local tableSource
    if #transposerTables > 1 then
      return nil, t("config_error_table_count", {
        count = #transposerTables,
      })
    elseif #transposerTables == 1 then
      tableSource = transposerSource(
        transposerTables[1].entry,
        transposerTables[1].info
      )
    else
      if #inventories.tables ~= 1 then
        return nil, t("config_error_table_count", {
          count = #inventories.tables,
        })
      end
      tableSource = adapterSource(inventories.tables[1])
    end

    local roleSides = {}
    local roleInfos = {}
    for _, role in ipairs(C.MANUAL_ROLES) do
      local side = config[role.key]
      if type(side) ~= "number" then
        return nil, t(role.missingKey)
      end
      local info = sides[side + 1]
      if not C.isOrdinaryInventory(info) then
        return nil, t(role.invalidKey)
      end
      roleSides[role.key] = side
      roleInfos[role.key] = info
    end
    for first = 1, #C.MANUAL_ROLES do
      for second = first + 1, #C.MANUAL_ROLES do
        if roleSides[C.MANUAL_ROLES[first].key]
            == roleSides[C.MANUAL_ROLES[second].key] then
          return nil, t("config_error_role_sides_distinct")
        end
      end
    end

    local sampleSide = roleSides.sampleSide
    local sampleInfo = roleInfos.sampleSide
    local ritualInputSide = roleSides.ritualInputSide
    local ritualInputInfo = roleInfos.ritualInputSide
    local externalInputSide = roleSides.externalInputSide
    local externalInputInfo = roleInfos.externalInputSide

    local ritualInputSource = transposerSource(selected, ritualInputInfo)
    local externalInputSource = transposerSource(selected, externalInputInfo)
    local inputTransfer = {
      transposerAddress = transposerAddress,
      device = device,
      fromSide = externalInputSide,
      toSide = ritualInputSide,
    }

    return {
      transposerAddress = transposerAddress,
      transposer = device,
      altarSide = altarSide,
      sampleSide = sampleSide,
      sampleSize = sampleInfo.size,
      table = tableSource,
      ritualInput = ritualInputSource,
      externalInput = externalInputSource,
      inputTransfer = inputTransfer,
    }
  end

  local function resolve(config)
    return resolveInternal(config)
  end

  self.listTransposerAddresses = function(_)
    return listTransposerAddresses()
  end
  self.proxyComponent = function(_, ...)
    return proxyComponent(...)
  end
  self.listTransposerSides = function(_, ...)
    return listTransposerSides(...)
  end
  self.listTransposers = function(_)
    return listTransposers()
  end
  self.listInventoryComponents = function(_)
    return listInventoryComponents()
  end
  self.resolve = function(_, ...)
    return resolve(...)
  end
  return self
end

return Hardware
