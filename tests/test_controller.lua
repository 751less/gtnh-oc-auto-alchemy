-- Controller tests
local Locale = require("alchemy_locale")
local Inventory = require("alchemy_inventory")
local Hardware = require("alchemy_hardware")
local Controller = require("alchemy_controller")
local RecipeBook = require("alchemy_recipes")
local C = require("alchemy_constants")

return function(S)
  local book = assert(RecipeBook.new(require("recipes")))
  local function recipe(id)
    return assert(book:getById(id))
  end
  local r001 = recipe("r001")
  local r006 = recipe("r006")
  local r007 = recipe("r007")
  local r018 = recipe("r018")
  local r020 = recipe("r020")
  local r054 = recipe("r054")
  local r060 = recipe("r060")

  local function assertProduct(actual, expected, message)
    S.assertTrue(actual ~= nil, message .. " product exists")
    S.assertEqual(actual.item, expected.output.item, message .. " product item")
    S.assertEqual(actual.damage, expected.output.damage, message .. " product damage")
    S.assertEqual(actual.count, expected.output.count, message .. " product count")
  end

  local function newController(world, recipeBook)
    local locale = Locale.new()
    local inventory = Inventory.new({ locale = locale })
    local hardware = Hardware.new({
      component = world.component,
      inventory = inventory,
      locale = locale,
    })
    local session, resolveError = hardware:resolve({
      transposerAddress = world.transposerAddress,
      altarSide = world.altarSide,
      sampleSide = world.sampleSide,
    })
    S.assertTrue(session ~= nil, tostring(resolveError))
    local controller = Controller.new({
      locale = locale,
      recipes = recipeBook or book,
      inventory = inventory,
      session = session,
    })
    return controller, locale
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    S.addSample(world, r006, 4)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "first sample ready")
    assertProduct(state.product, r006, "first sample")
    S.assertEqual(state.activeRecipeId, "r006", "active recipe")
    S.assertEqual(state.targetRecipeId, "r006", "target recipe")
    S.assertEqual(world.altarSlots[1].name, "minecraft:clay", "altar sample")
    S.assertEqual(world.altarSlots[1].size, 1, "altar sample size")
    S.assertEqual(world.sampleSlots[1].size, 3, "sample stock decremented")
    S.assertEqual(world.transferCount, 1, "one transfer")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    S.setAltar(world, r006)
    S.addSample(world, r006, 4)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "already ready")
    S.assertEqual(world.transferCount, 0, "no transfer when ready")
    S.assertEqual(world.sampleSlots[1].size, 4, "stock unchanged")
  end

  do
    local world = S.newWorld({
      inventoryAddresses = {},
      extraTransposers = {
        {
          address = "transposerTable0",
          sides = { [1] = { source = "table" } },
        },
        {
          address = "transposerInput0",
          sides = { [1] = { source = "input" } },
        },
      },
    })
    S.fillInput(world, r006)
    S.addSample(world, r006, 4)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "multi transposer ready")
    assertProduct(state.product, r006, "multi transposer product")
    S.assertEqual(world.altarSlots[1].name, "minecraft:clay", "multi transposer altar")
    S.assertEqual(world.sampleSlots[1].size, 3, "multi transposer stock")
    S.assertTrue(world.transposerBatchReads > 0, "transposer batch reads used")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    S.setAltar(world, r001)
    S.setTableBusy(world)
    world.inputReadError = "input must not be read while busy"
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_WAITING_TABLE, "busy phase")
    assertProduct(state.product, r001, "active product while busy")
    S.assertEqual(state.targetRecipeId, nil, "no target while busy")
    S.assertEqual(world.altarSlots[1].name, "minecraft:gunpowder", "altar untouched")
    S.assertEqual(world.transferCount, 0, "no transfers while busy")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    S.setAltar(world, r001)
    S.addSample(world, r006, 4)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "swap ready")
    assertProduct(state.product, r006, "swap product")
    S.assertEqual(state.activeRecipeId, "r006", "swap active")
    S.assertEqual(world.altarSlots[1].name, "minecraft:clay", "new sample on altar")
    S.assertEqual(world.sampleSlots[2].name, "minecraft:gunpowder", "old sample returned")
    S.assertEqual(world.sampleSlots[2].size, 1, "old sample size")
    S.assertEqual(world.transferCount, 2, "remove + place")
    S.assertEqual(world.sampleSlots[1].size, 3, "new sample stock")
  end

  do
    local world = S.newWorld()
    S.setAltar(world, r001)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_WAITING_INPUT, "empty input phase")
    S.assertEqual(state.product, nil, "empty input product")
    S.assertEqual(world.altarSlots[1], nil, "altar cleared")
    S.assertEqual(world.sampleSlots[1].name, "minecraft:gunpowder", "sample returned")
    S.assertEqual(world.transferCount, 1, "only removal")
  end

  do
    local world = S.newWorld()
    world.inputSlots[1] = S.stack("minecraft:hardened_clay", 5, 4)
    S.setAltar(world, r001)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_WAITING_RECIPE, "partial phase")
    S.assertEqual(state.product, nil, "partial product")
    S.assertEqual(world.altarSlots[1], nil, "partial clears altar")
    S.assertEqual(world.sampleSlots[1].name, "minecraft:gunpowder", "old sample returned")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    S.setAltar(world, r001)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_WAITING_SAMPLE, "waiting sample phase")
    S.assertEqual(state.error, nil, "missing sample is not an error")
    assertProduct(state.product, r006, "missing sample target product")
    S.assertEqual(state.activeRecipeId, nil, "no active sample")
    S.assertEqual(world.altarSlots[1], nil, "altar empty")
    S.assertEqual(world.sampleSlots[1].name, "minecraft:gunpowder", "old sample returned")

    S.addSample(world, r006, 1)
    state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "recovered sample phase")
    assertProduct(state.product, r006, "recovered product")
    S.assertEqual(world.altarSlots[1].name, "minecraft:clay", "recovered altar")
    S.assertEqual(world.sampleSlots[2], nil, "single added sample consumed")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    S.setAltar(world, r001)
    for slot = 1, world.sampleSize do
      world.sampleSlots[slot] = S.outputStack(r018, 1)
    end
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_ERROR, "full sample container phase")
    S.assertContains(tostring(state.error), "no empty slot", "full sample error")
    S.assertEqual(world.altarSlots[1].name, "minecraft:gunpowder", "old sample stays")
    S.assertEqual(world.transferCount, 0, "no transfer on full container")
    assertProduct(state.product, r001, "old product remains visible")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    S.setAltar(world, r001)
    S.addSample(world, r006, 4)
    local raced = false
    world.afterTransfer = function(w, fromSide, toSide)
      if not raced and fromSide == w.altarSide and toSide == w.sampleSide then
        raced = true
        S.setTableBusy(w)
      end
    end
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_WAITING_TABLE, "race phase")
    S.assertTrue(raced, "race hook fired")
    S.assertEqual(world.altarSlots[1].name, "minecraft:gunpowder", "old sample restored")
    S.assertEqual(world.transferCount, 2, "remove + restore")
    assertProduct(state.product, r001, "restored active product")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    S.setAltar(world, r001)
    S.addSample(world, r006, 4)
    world.inputReadError = "input boom"
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_ERROR, "input error phase")
    S.assertContains(tostring(state.error), "input boom", "input error detail")
    S.assertEqual(world.altarSlots[1].name, "minecraft:gunpowder", "old sample untouched on error")

    world.inputReadError = nil
    controller:retry()
    state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "retry recovers")
    S.assertEqual(world.altarSlots[1].name, "minecraft:clay", "retry swaps")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    S.setAltar(world, r001)
    S.addSample(world, r006, 4)
    world.transferError = "transfer boom"
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_ERROR, "removal failure phase")
    S.assertContains(tostring(state.error), "Failed to remove", "removal failure text")
    S.assertContains(tostring(state.error), "transfer boom", "removal failure reason")
    S.assertEqual(world.altarSlots[1].name, "minecraft:gunpowder", "old sample remains")

    world.transferError = nil
    controller:retry()
    state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "removal retry recovers")
    S.assertEqual(world.altarSlots[1].name, "minecraft:clay", "removal retry swaps")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    world.altarSlots[1] = S.outputStack(r001, 3)
    S.addSample(world, r006, 1)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "stack removal phase")
    S.assertEqual(world.sampleSlots[2].name, "minecraft:gunpowder", "old stack moved")
    S.assertEqual(world.sampleSlots[2].size, 3, "old stack preserved")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r007)
    S.setAltar(world, r001)
    S.setTableBusy(world)
    S.addSample(world, r007, 1)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_WAITING_TABLE, "transition busy phase")
    assertProduct(state.product, r001, "old active product")
    S.assertEqual(world.altarSlots[1].name, "minecraft:gunpowder", "old sample while busy")

    world.tableSlots[7] = nil
    state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "transition idle phase")
    assertProduct(state.product, r007, "new active product")
    S.assertEqual(world.altarSlots[1].name, "minecraft:string", "new sample after idle")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    S.addSample(world, r006, 1)
    local originalGetAll = world.inputDevice.getAllStacks
    local replaced = false
    world.inputDevice.getAllStacks = function()
      local result = originalGetAll()
      if not replaced then
        replaced = true
        S.setAltar(world, r007)
      end
      return result
    end
    local controller = newController(world)
    local state = controller:update()
    S.assertTrue(replaced, "late sample hook fired")
    S.assertEqual(state.phase, C.PHASE_READY, "late sample refresh ready")
    assertProduct(state.product, r006, "late sample product")
    S.assertEqual(world.altarSlots[1].name, "minecraft:clay", "late sample replaced")
    S.assertEqual(world.sampleSlots[2].name, "minecraft:string", "late sample returned")
    S.assertEqual(world.sampleSlots[2].size, 1, "late sample preserved")
  end

  do
    local ambiguousBook = assert(RecipeBook.new({
      recipes = {
        {
          id = "amb1",
          output = { item = "test:out_a", damage = 0, count = 1 },
          inputs = {
            { item = "minecraft:stone", damage = 0, count = 1, wildcard = false },
          },
          bloodOrbLevel = 1,
          amountNeeded = 10,
        },
        {
          id = "amb2",
          output = { item = "test:out_b", damage = 0, count = 1 },
          inputs = {
            { item = "minecraft:stone", damage = 0, count = 1, wildcard = false },
          },
          bloodOrbLevel = 1,
          amountNeeded = 10,
        },
      },
    }))
    local world = S.newWorld()
    world.inputSlots[1] = S.stack("minecraft:stone", 0, 1)
    world.altarSlots[1] = S.stack("test:out_a", 0, 1)
    world.sampleSlots[1] = S.stack("test:out_b", 0, 1)
    local controller = newController(world, ambiguousBook)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_ERROR, "ambiguous input phase")
    S.assertContains(tostring(state.error), "Multiple recipes", "ambiguous error text")
    S.assertEqual(world.altarSlots[1], nil, "ambiguous input leaves altar empty")
    S.assertEqual(world.sampleSlots[2].name, "test:out_a", "old sample returned")
    S.assertEqual(world.transferCount, 1, "only the old sample was moved")
    S.assertEqual(state.product, nil, "ambiguous product is unknown")
    S.assertEqual(state.activeRecipeId, nil, "ambiguous active recipe")
    S.assertEqual(state.targetRecipeId, nil, "ambiguous target recipe")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r020)
    S.addSample(world, r020, 4)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "count product ready")
    assertProduct(state.product, r020, "count product")
    S.assertEqual(state.product.count, 4, "count product count")
    S.assertEqual(world.altarSlots[1].name, "AWWayofTime:largeBloodStoneBrick", "count product sample")
  end
  do
    local world = S.newWorld()
    S.fillInput(world, r054)
    S.addSample(world, r054, 1)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "TGregworks ready")
    assertProduct(state.product, r054, "TGregworks product")
    S.assertEqual(world.altarSlots[1].name, "AWWayofTime:bloodMagicBaseAlchemyItems", "TGregworks sample")
  end
  do
    local world = S.newWorld()
    S.fillInput(world, r060)
    S.addSample(world, r060, 8)
    local controller = newController(world)
    local state = controller:update()
    S.assertEqual(state.phase, C.PHASE_READY, "shulker ready")
    assertProduct(state.product, r060, "shulker product")
    S.assertEqual(world.altarSlots[1].size, 1, "shulker sample one item")
    S.assertEqual(world.sampleSlots[1].size, 7, "shulker stock decremented by one")
  end
end
