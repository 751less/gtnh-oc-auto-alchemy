-- Inventory tests
local Locale = require("alchemy_locale")
local Inventory = require("alchemy_inventory")

return function(S)
  local locale = Locale.new()
  local inventory = Inventory.new({ locale = locale })
  local world = S.newWorld({ inputSize = 3, sampleSize = 2 })
  world.inputSlots[1] = S.stack("minecraft:redstone", 0, 2)
  world.inputSlots[3] = S.stack("minecraft:gunpowder", 0, 1)
  world.sampleSlots[1] = S.stack("minecraft:clay", 0, 4)
  world.altarSlots[1] = S.stack("minecraft:coal", 0, 3)
  world.tableSlots[7] = S.stack("minecraft:stone", 0, 1)

  local inputInfo, inputError = inventory:getAdapterInfo(world.inputDevice)
  S.assertTrue(inputInfo ~= nil, tostring(inputError))
  S.assertEqual(inputInfo.name, "container.chest", "input inventory name")
  S.assertEqual(inputInfo.size, 3, "input inventory size")

  local tableInfo = inventory:getAdapterInfo(world.tableDevice)
  S.assertEqual(tableInfo.name, "aw.TEWritingTable", "table inventory name")
  S.assertEqual(tableInfo.size, 7, "table inventory size")

  local input, readError = inventory:readAdapter(world.inputDevice, 3)
  S.assertTrue(input ~= nil, tostring(readError))
  S.assertEqual(world.inputBatchReads, 1, "adapter batch read used")
  S.assertEqual(input[1].name, "minecraft:redstone", "adapter slot 1")
  S.assertEqual(input[1].size, 2, "adapter stack size")
  S.assertEqual(input[2], nil, "adapter empty slot")
  S.assertEqual(input[3].name, "minecraft:gunpowder", "adapter slot 3")

  local tableStacks = inventory:readAdapter(world.tableDevice, 7)
  S.assertEqual(world.tableBatchReads, 1, "table batch read used")
  S.assertEqual(tableStacks[7].name, "minecraft:stone", "table output slot")

  local altarInfo = inventory:getTransposerSideInfo(
    world.transposer,
    world.altarSide
  )
  S.assertEqual(altarInfo.name, "tile.bloodAltar", "altar side name")
  S.assertEqual(altarInfo.size, 1, "altar side size")
  local sampleInfo = inventory:getTransposerSideInfo(
    world.transposer,
    world.sampleSide
  )
  S.assertEqual(sampleInfo.size, 2, "sample side size")
  S.assertEqual(
    inventory:getTransposerSideInfo(world.transposer, 0),
    nil,
    "empty transposer side"
  )

  local altarStack = inventory:readTransposerSlot(
    world.transposer,
    world.altarSide,
    1
  )
  S.assertEqual(altarStack.name, "minecraft:coal", "altar slot read")
  S.assertEqual(altarStack.size, 3, "altar stack size")
  S.assertEqual(
    inventory:readTransposerSlot(world.transposer, world.sampleSide, 2),
    nil,
    "empty transposer slot"
  )

  local samples = inventory:readTransposerSide(
    world.transposer,
    world.sampleSide,
    2
  )
  S.assertEqual(world.transposerBatchReads, 1, "transposer batch read used")
  S.assertEqual(samples[1].name, "minecraft:clay", "sample side read")
  S.assertEqual(samples[1].size, 4, "sample stack size")

  S.assertEqual(inventory:findEmptySlot(samples, 2), 2, "empty sample slot")
  samples[2] = S.stack("minecraft:stone", 0, 1)
  S.assertEqual(inventory:findEmptySlot(samples, 2), nil, "full sample slots")

  local moved, moveError = inventory:transfer(
    world.transposer,
    world.altarSide,
    world.sampleSide,
    3,
    1,
    2
  )
  S.assertEqual(moved, 3, tostring(moveError))
  S.assertEqual(world.altarSlots[1], nil, "altar emptied")
  S.assertEqual(world.sampleSlots[2].name, "minecraft:coal", "sample received")
  S.assertEqual(world.sampleSlots[2].size, 3, "sample received size")
  moved, moveError = inventory:transfer(
    world.transposer,
    world.sampleSide,
    world.altarSide,
    1,
    1,
    1
  )
  S.assertEqual(moved, 1, tostring(moveError))
  S.assertEqual(world.altarSlots[1].name, "minecraft:clay", "altar received")
  S.assertEqual(world.sampleSlots[1].size, 3, "sample decremented")

  world.transferError = "transfer boom"
  local failedMove, failedReason = inventory:transfer(
    world.transposer,
    world.sampleSide,
    world.altarSide,
    1,
    1,
    1
  )
  S.assertEqual(failedMove, nil, "failed transfer returns nil")
  S.assertContains(tostring(failedReason), "transfer boom", "transfer error reason")
  world.transferError = nil

  world.inputReadError = "input boom"
  local failedInput, inputReadError = inventory:readAdapter(world.inputDevice, 3)
  S.assertEqual(failedInput, nil, "input read error")
  S.assertContains(tostring(inputReadError), "input boom", "input error reason")
  world.inputReadError = nil

  world.altarReadError = "altar boom"
  local failedAltar, altarError = inventory:readTransposerSlot(
    world.transposer,
    world.altarSide,
    1
  )
  S.assertEqual(failedAltar, nil, "altar read error")
  S.assertContains(tostring(altarError), "altar boom", "altar error reason")
  world.altarReadError = nil

  world.sampleReadError = "sample boom"
  local failedSamples, sampleError = inventory:readTransposerSide(
    world.transposer,
    world.sampleSide,
    2
  )
  S.assertEqual(failedSamples, nil, "sample read error")
  S.assertContains(tostring(sampleError), "sample boom", "sample error reason")
  world.sampleReadError = nil

  world.inputSlots[1] = { name = "broken", damage = 0, size = 0 }
  local invalid, invalidError = inventory:readAdapter(world.inputDevice, 3)
  S.assertEqual(invalid, nil, "invalid stack rejected")
  S.assertContains(tostring(invalidError), "slot 1", "invalid stack slot")
  world.inputSlots[1] = nil

  local noInfo, noInfoError = inventory:getAdapterInfo(nil)
  S.assertEqual(noInfo, nil, "nil adapter info")
  S.assertTrue(type(noInfoError) == "string", "nil adapter error")

  local fallbackWorld = S.newWorld({ inputSize = 3, sampleSize = 2 })
  fallbackWorld.inputSlots[2] = S.stack("minecraft:iron_ingot", 0, 2)
  fallbackWorld.tableSlots[3] = S.stack("minecraft:gold_ingot", 0, 1)
  fallbackWorld.sampleSlots[2] = S.stack("minecraft:clay", 0, 4)
  fallbackWorld.inputDevice.getAllStacks = nil
  fallbackWorld.tableDevice.getAllStacks = nil
  fallbackWorld.transposer.getAllStacks = nil
  local fallbackInput = inventory:readAdapter(fallbackWorld.inputDevice, 3)
  S.assertEqual(fallbackInput[2].name, "minecraft:iron_ingot", "fallback input read")
  local fallbackTable = inventory:readAdapter(fallbackWorld.tableDevice, 7)
  S.assertEqual(fallbackTable[3].name, "minecraft:gold_ingot", "fallback table read")
  local fallbackSamples = inventory:readTransposerSide(
    fallbackWorld.transposer,
    fallbackWorld.sampleSide,
    2
  )
  S.assertEqual(fallbackSamples[2].name, "minecraft:clay", "fallback transposer read")
  S.assertEqual(fallbackWorld.inputBatchReads, 0, "fallback did not use batch")

  do
    local proxyWorld = S.newWorld({ inputSize = 3, sampleSize = 2 })
    proxyWorld.inputSlots[1] = S.stack("minecraft:redstone", 0, 2)
    proxyWorld.sampleSlots[1] = S.stack("minecraft:clay", 0, 4)
    proxyWorld.altarSlots[1] = S.stack("minecraft:coal", 0, 3)

    local function callable(value)
      return setmetatable({}, {
        __call = function(_, ...)
          return value(...)
        end,
      })
    end
    local function callableProxy(device)
      local proxy = {}
      for key, value in pairs(device) do
        if type(value) == "function" then
          proxy[key] = callable(value)
        else
          proxy[key] = value
        end
      end
      return proxy
    end

    local baseGetAllStacks = proxyWorld.transposer.getAllStacks
    proxyWorld.transposer.getAllStacks = function(side)
      local iterator = baseGetAllStacks(side)
      if iterator and iterator.getAll then
        iterator.getAll = callable(iterator.getAll)
      end
      return iterator
    end
    local transposer = callableProxy(proxyWorld.transposer)

    local sideInfo = inventory:getTransposerSideInfo(
      transposer,
      proxyWorld.altarSide
    )
    S.assertTrue(sideInfo ~= nil, "callable proxy side info")
    S.assertEqual(sideInfo.name, "tile.bloodAltar", "callable proxy altar name")
    S.assertEqual(sideInfo.size, 1, "callable proxy altar size")
    local altarStack = inventory:readTransposerSlot(
      transposer,
      proxyWorld.altarSide,
      1
    )
    S.assertTrue(altarStack ~= nil, "callable proxy slot read")
    S.assertEqual(altarStack.name, "minecraft:coal", "callable proxy stack")
    local samples = inventory:readTransposerSide(
      transposer,
      proxyWorld.sampleSide,
      2
    )
    S.assertTrue(samples ~= nil, "callable proxy side read")
    S.assertEqual(samples[1].name, "minecraft:clay", "callable proxy sample")
    S.assertEqual(proxyWorld.transposerBatchReads, 1, "callable proxy batch read")
    local moved = inventory:transfer(
      transposer,
      proxyWorld.altarSide,
      proxyWorld.sampleSide,
      3,
      1,
      2
    )
    S.assertEqual(moved, 3, "callable proxy transfer")
    S.assertEqual(
      proxyWorld.sampleSlots[2].name,
      "minecraft:coal",
      "callable proxy transfer result"
    )

    local inputProxy = callableProxy(proxyWorld.inputDevice)
    local adapterInfo = inventory:getAdapterInfo(inputProxy)
    S.assertTrue(adapterInfo ~= nil, "callable proxy adapter info")
    S.assertEqual(adapterInfo.name, "container.chest", "callable proxy adapter name")
    local inputStacks = inventory:readAdapter(inputProxy, 3)
    S.assertTrue(inputStacks ~= nil, "callable proxy adapter read")
    S.assertEqual(
      inputStacks[1].name,
      "minecraft:redstone",
      "callable proxy adapter stack"
    )
  end
end
