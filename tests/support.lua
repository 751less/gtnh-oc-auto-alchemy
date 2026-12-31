-- Offline OpenComputers test doubles and assertions
local Support = {}

function Support.assertEqual(actual, expected, message)
  if actual ~= expected then
    error(string.format(
      "%s (expected %s, got %s)",
      message or "assertion failed",
      tostring(expected),
      tostring(actual)
    ), 2)
  end
end

function Support.assertTrue(condition, message)
  if not condition then
    error(message or "assertion failed", 2)
  end
end

function Support.assertContains(haystack, needle, message)
  if not tostring(haystack):find(needle, 1, true) then
    error(string.format(
      "%s (missing %q in %q)",
      message or "text not found",
      tostring(needle),
      tostring(haystack)
    ), 2)
  end
end

function Support.cloneStack(stack)
  if not stack then
    return nil
  end
  return {
    name = stack.name,
    damage = stack.damage,
    size = stack.size,
  }
end

function Support.stack(name, damage, size)
  return {
    name = name,
    damage = damage or 0,
    size = size or 1,
  }
end

function Support.outputStack(recipe, count)
  return {
    name = recipe.output.item,
    damage = recipe.output.damage,
    size = count or recipe.output.count,
  }
end

function Support.inputStack(ingredient)
  local damage = ingredient.damage
  if ingredient.wildcard then
    if ingredient.item == "minecraft:wool" then
      damage = 14
    elseif ingredient.item == "minecraft:hardened_clay" then
      damage = 5
    else
      damage = 0
    end
  end
  return {
    name = ingredient.item,
    damage = damage,
    size = ingredient.count,
  }
end

function Support.clearSlots(slots, size)
  for slot = 1, size do
    slots[slot] = nil
  end
end

function Support.fillInput(world, recipe)
  Support.clearSlots(world.inputSlots, world.inputSize)
  for index, ingredient in ipairs(recipe.inputs) do
    world.inputSlots[index] = Support.inputStack(ingredient)
  end
end

function Support.addSample(world, recipe, count)
  for slot = 1, world.sampleSize do
    if world.sampleSlots[slot] == nil then
      world.sampleSlots[slot] = Support.outputStack(recipe, count)
      return slot
    end
  end
  error("sample container is full")
end

function Support.setAltar(world, recipe)
  world.altarSlots[1] = recipe and Support.outputStack(recipe, 1) or nil
end

function Support.setTableOutput(world, stack)
  world.tableSlots[7] = stack or Support.stack("minecraft:stone", 0, 1)
end

function Support.setTableBusy(world)
  world.tableSlots[7] = Support.stack("minecraft:stone", 0, 1)
end

function Support.newFakeFS(initialFiles)
  local fs = {
    files = initialFiles or {},
  }
  function fs.exists(path)
    return fs.files[path] ~= nil
  end
  function fs.open(path, mode)
    if mode == "r" then
      local content = fs.files[path]
      if content == nil then
        return nil, "no such file"
      end
      local position = 1
      local closed = false
      local handle = {}
      handle.read = function(_, count)
        if closed or position > #content then
          return nil
        end
        local chunk = content:sub(position, position + (count or 4096) - 1)
        position = position + #chunk
        return chunk
      end
      handle.close = function(_)
        closed = true
        return true
      end
      return handle
    elseif mode == "w" then
      local buffer = ""
      fs.files[path] = ""
      local handle = {}
      handle.write = function(_, data)
        buffer = buffer .. tostring(data)
        fs.files[path] = buffer
        return true
      end
      handle.close = function(_)
        fs.files[path] = buffer
        return true
      end
      return handle
    end
    return nil, "unsupported mode"
  end
  return fs
end

function Support.newFakeView()
  local view = {
    lines = {},
    draws = 0,
    resets = 0,
  }
  function view:draw(lines, width, height)
    view.lines = {}
    for index, line in ipairs(lines or {}) do
      view.lines[index] = {
        text = line.text,
        color = line.color,
      }
    end
    view.width = width
    view.height = height
    view.draws = view.draws + 1
  end
  function view:reset()
    view.resets = view.resets + 1
  end
  return view
end

function Support.newFakeTerm(width, height)
  width = width or 50
  height = height or 16
  local term = {
    width = width,
    height = height,
    writes = {},
    clears = 0,
    cursorBlink = nil,
  }
  local gpu = {}
  gpu.setBackground = function() end
  gpu.setForeground = function() end
  gpu.fill = function() end
  gpu.set = function() end
  term.gpu = function()
    return gpu
  end
  term.getViewport = function()
    return width, height, 0, 0
  end
  term.clear = function()
    term.clears = term.clears + 1
  end
  term.setCursor = function() end
  term.setCursorBlink = function(value)
    term.cursorBlink = value
  end
  term.write = function(value)
    term.writes[#term.writes + 1] = tostring(value)
  end
  return term, gpu
end

function Support.newFakeEvent(events)
  local fakeEvent = {
    queue = events or {},
    pulls = 0,
  }
  function fakeEvent.pull()
    fakeEvent.pulls = fakeEvent.pulls + 1
    if #fakeEvent.queue == 0 then
      error("fake event queue exhausted")
    end
    local item = table.remove(fakeEvent.queue, 1)
    if type(item) == "function" then
      return item()
    end
    return table.unpack(item, 1, item.n or #item)
  end
  return fakeEvent
end

function Support.key(char, code, address)
  return {
    "key_down",
    address or "keyboard0",
    char,
    code,
  }
end

function Support.newWorld(options)
  options = options or {}
  local world = {
    altarSide = options.altarSide or 3,
    sampleSide = options.sampleSide or 2,
    inputSize = options.inputSize or 27,
    sampleSize = options.sampleSize or 9,
    inputSlots = {},
    tableSlots = {},
    altarSlots = {},
    sampleSlots = {},
    inputAddress = options.inputAddress or "input0",
    tableAddress = options.tableAddress or "table0",
    transposerAddress = options.transposerAddress or "transposer0",
    inputName = options.inputName or "container.chest",
    sampleName = options.sampleName or "tile.chest",
    transposerAltarName = options.transposerAltarName or "tile.bloodAltar",
    devices = {},
    extraSides = options.extraSides or {},
    transferCount = 0,
    inputBatchReads = 0,
    tableBatchReads = 0,
    transposerBatchReads = 0,
  }

  local input = {}
  input.getInventorySize = function()
    return world.inputSize
  end
  input.getInventoryName = function()
    return world.inputName
  end
  input.getStackInSlot = function(slot)
    if world.inputReadError then
      error(world.inputReadError)
    end
    return Support.cloneStack(world.inputSlots[slot])
  end
  input.getAllStacks = function()
    if world.inputReadError then
      error(world.inputReadError)
    end
    world.inputBatchReads = world.inputBatchReads + 1
    local stacks = {}
    for slot = 1, world.inputSize do
      stacks[slot] = Support.cloneStack(world.inputSlots[slot])
    end
    return stacks
  end
  world.inputDevice = input

  local tableDevice = {}
  tableDevice.getInventorySize = function()
    return 7
  end
  tableDevice.getInventoryName = function()
    return "aw.TEWritingTable"
  end
  tableDevice.getStackInSlot = function(slot)
    if world.tableReadError then
      error(world.tableReadError)
    end
    return Support.cloneStack(world.tableSlots[slot])
  end
  tableDevice.getAllStacks = function()
    if world.tableReadError then
      error(world.tableReadError)
    end
    world.tableBatchReads = world.tableBatchReads + 1
    local stacks = {}
    for slot = 1, 7 do
      stacks[slot] = Support.cloneStack(world.tableSlots[slot])
    end
    return stacks
  end
  world.tableDevice = tableDevice

  local function resolveSideSpec(spec)
    if type(spec) ~= "table" then
      return nil
    end
    if spec.source == "table" then
      return {
        name = "tile.blockWritingTable",
        size = 7,
        slots = world.tableSlots,
      }
    elseif spec.source == "input" then
      return {
        name = "tile.chest",
        size = world.inputSize,
        slots = world.inputSlots,
      }
    elseif spec.source == "sample" then
      return {
        name = world.sampleName,
        size = world.sampleSize,
        slots = world.sampleSlots,
      }
    elseif spec.source == "altar" then
      return {
        name = world.transposerAltarName,
        size = 1,
        slots = world.altarSlots,
      }
    end
    return spec
  end

  local function sideInventory(side)
    if side == world.altarSide then
      return {
        name = world.transposerAltarName,
        size = 1,
        slots = world.altarSlots,
      }
    elseif side == world.sampleSide then
      return {
        name = world.sampleName,
        size = world.sampleSize,
        slots = world.sampleSlots,
      }
    end
    local extra = world.extraSides[side]
    if extra then
      return resolveSideSpec(extra)
    end
    return nil
  end

  local transposer = {}
  transposer.getInventorySize = function(side)
    local inventory = sideInventory(side)
    if not inventory then
      return nil, "no inventory"
    end
    return inventory.size
  end
  transposer.getInventoryName = function(side)
    local inventory = sideInventory(side)
    if not inventory then
      return nil, "no inventory"
    end
    return inventory.name
  end
  transposer.getStackInSlot = function(side, slot)
    local inventory = sideInventory(side)
    if not inventory then
      return nil, "no inventory"
    end
    if side == world.altarSide and world.altarReadError then
      error(world.altarReadError)
    end
    if side == world.sampleSide and world.sampleReadError then
      error(world.sampleReadError)
    end
    return Support.cloneStack(inventory.slots[slot])
  end
  transposer.getAllStacks = function(side)
    local inventory = sideInventory(side)
    if not inventory then
      return nil, "no inventory"
    end
    if side == world.altarSide and world.altarReadError then
      error(world.altarReadError)
    end
    if side == world.sampleSide and world.sampleReadError then
      error(world.sampleReadError)
    end
    world.transposerBatchReads = world.transposerBatchReads + 1
    local all = {}
    for index = 0, inventory.size - 1 do
      local stack = inventory.slots[index + 1]
      all[index] = stack and Support.cloneStack(stack) or {}
    end
    return {
      getAll = function(_)
        return all
      end,
    }
  end
  transposer.transferItem = function(
    fromSide,
    toSide,
    count,
    fromSlot,
    toSlot
  )
    world.transferCount = world.transferCount + 1
    if world.transferError then
      return nil, world.transferError
    end
    local source = sideInventory(fromSide)
    local sink = sideInventory(toSide)
    if not source or not sink then
      return nil, "no inventory"
    end
    local stack = source.slots[fromSlot]
    if not stack then
      return 0
    end
    local amount = math.min(count, stack.size)
    if toSlot == nil then
      for slot = 1, sink.size do
        if sink.slots[slot] == nil then
          toSlot = slot
          break
        end
      end
    end
    if toSlot == nil or toSlot < 1 or toSlot > sink.size then
      return 0
    end
    local target = sink.slots[toSlot]
    if target == nil then
      sink.slots[toSlot] = {
        name = stack.name,
        damage = stack.damage,
        size = amount,
      }
    elseif target.name == stack.name and target.damage == stack.damage then
      target.size = target.size + amount
    else
      return 0
    end
    stack.size = stack.size - amount
    if stack.size <= 0 then
      source.slots[fromSlot] = nil
    end
    if world.afterTransfer then
      world.afterTransfer(world, fromSide, toSide, amount, fromSlot, toSlot)
    end
    return amount
  end
  world.transposer = transposer

  world.devices[world.inputAddress] = input
  world.devices[world.tableAddress] = tableDevice
  world.devices[world.transposerAddress] = transposer

  world.inventoryAddresses = {
    world.inputAddress,
    world.tableAddress,
  }
  world.transposerAddresses = { world.transposerAddress }

  for index, extra in ipairs(options.extraTransposers or {}) do
    local address = extra.address or ("transposerExtra" .. index)
    local sideSpecs = extra.sides or {}
    local device = {}
    device.getInventorySize = function(side)
      local inventory = resolveSideSpec(sideSpecs[side])
      if not inventory then
        return nil, "no inventory"
      end
      return inventory.size
    end
    device.getInventoryName = function(side)
      local inventory = resolveSideSpec(sideSpecs[side])
      if not inventory then
        return nil, "no inventory"
      end
      return inventory.name
    end
    device.getStackInSlot = function(side, slot)
      local inventory = resolveSideSpec(sideSpecs[side])
      if not inventory then
        return nil, "no inventory"
      end
      return Support.cloneStack(inventory.slots[slot])
    end
    device.getAllStacks = function(side)
      local inventory = resolveSideSpec(sideSpecs[side])
      if not inventory then
        return nil, "no inventory"
      end
      world.transposerBatchReads = world.transposerBatchReads + 1
      local all = {}
      for slotIndex = 0, inventory.size - 1 do
        local stack = inventory.slots[slotIndex + 1]
        all[slotIndex] = stack and Support.cloneStack(stack) or {}
      end
      return {
        getAll = function(_)
          return all
        end,
      }
    end
    world.devices[address] = device
    world.transposerAddresses[#world.transposerAddresses + 1] = address
  end

  for _, extra in ipairs(options.extraInventories or {}) do
    local device = {}
    device.getInventorySize = function()
      return extra.size or 1
    end
    device.getInventoryName = function()
      return extra.name or "container.chest"
    end
    device.getStackInSlot = function()
      return nil
    end
    world.devices[extra.address] = device
    world.inventoryAddresses[#world.inventoryAddresses + 1] = extra.address
  end
  if options.inventoryAddresses then
    world.inventoryAddresses = options.inventoryAddresses
  end
  if options.transposerAddresses then
    world.transposerAddresses = options.transposerAddresses
  end

  world.component = {}
  world.component.list = function(kind)
    local addresses
    if kind == "inventory" then
      addresses = world.inventoryAddresses
    elseif kind == "transposer" then
      addresses = world.transposerAddresses
    else
      addresses = {}
    end
    local index = 0
    return function()
      index = index + 1
      return addresses[index]
    end
  end
  world.component.proxy = function(address)
    return world.devices[address]
  end
  return world
end

return Support
