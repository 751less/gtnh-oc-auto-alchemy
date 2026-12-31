-- Hardware tests
local Locale = require("alchemy_locale")
local Inventory = require("alchemy_inventory")
local Hardware = require("alchemy_hardware")

return function(S)
  local locale = Locale.new()
  local inventory = Inventory.new({ locale = locale })

  local function build(world)
    return Hardware.new({
      component = world.component,
      inventory = inventory,
      locale = locale,
    })
  end

  local function configFor(world)
    return {
      transposerAddress = world.transposerAddress,
      altarSide = world.altarSide,
      sampleSide = world.sampleSide,
    }
  end

  local function multiTransposerWorld(withAdapterInventories)
    local options = {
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
    }
    if not withAdapterInventories then
      options.inventoryAddresses = {}
    end
    return S.newWorld(options)
  end

  local world = S.newWorld()
  local hardware = build(world)

  local addresses, addressError = hardware:listTransposerAddresses()
  S.assertTrue(addresses ~= nil, tostring(addressError))
  S.assertEqual(#addresses, 1, "one transposer")
  S.assertEqual(addresses[1], "transposer0", "transposer address")

  local sides, sidesError = hardware:listTransposerSides("transposer0")
  S.assertTrue(sides ~= nil, tostring(sidesError))
  S.assertTrue(sides[world.altarSide + 1].isAltar, "altar side detected")
  S.assertEqual(sides[world.altarSide + 1].name, "tile.bloodAltar", "altar block name")
  S.assertEqual(sides[world.sampleSide + 1].name, "tile.chest", "sample side name")
  S.assertEqual(sides[world.altarSide + 1].size, 1, "altar size")
  S.assertEqual(hardware:findAltarSide(sides), world.altarSide, "unique altar side")
  S.assertEqual(
    hardware:findSampleSide(sides, world.altarSide),
    world.sampleSide,
    "unique sample side"
  )

  local inventories, inventoryError = hardware:listInventoryComponents()
  S.assertTrue(inventories ~= nil, tostring(inventoryError))
  S.assertEqual(#inventories.all, 2, "two adapter inventories")
  S.assertEqual(#inventories.tables, 1, "one table")
  S.assertEqual(#inventories.inputs, 1, "one input container")
  S.assertEqual(inventories.tables[1].name, "aw.TEWritingTable", "table name")
  S.assertEqual(inventories.inputs[1].name, "container.chest", "input name")

  local session, resolveError = hardware:resolve(configFor(world))
  S.assertTrue(session ~= nil, tostring(resolveError))
  S.assertEqual(session.table.address, world.tableAddress, "session table")
  S.assertEqual(session.input.address, world.inputAddress, "session input")
  S.assertEqual(session.altarSide, world.altarSide, "session altar side")
  S.assertEqual(session.sampleSide, world.sampleSide, "session sample side")
  S.assertEqual(session.sampleSize, world.sampleSize, "session sample size")
  S.assertEqual(session.transposer, world.transposer, "session transposer")

  do
    local mtWorld = multiTransposerWorld(false)
    local mtHardware = build(mtWorld)
    local transposers, transposerError = mtHardware:listTransposers()
    S.assertTrue(transposers ~= nil, tostring(transposerError))
    S.assertEqual(#transposers, 3, "three transposers discovered")
    local mtSession, mtError = mtHardware:resolve(configFor(mtWorld))
    S.assertTrue(mtSession ~= nil, tostring(mtError))
    S.assertEqual(mtSession.transposer, mtWorld.transposer, "altar transposer")
    S.assertEqual(mtSession.table.transport, "transposer", "table via transposer")
    S.assertEqual(mtSession.table.address, "transposerTable0", "table transposer address")
    S.assertEqual(mtSession.table.side, 1, "table transposer side")
    S.assertEqual(mtSession.table.size, 7, "table transposer size")
    S.assertEqual(mtSession.input.transport, "transposer", "input via transposer")
    S.assertEqual(mtSession.input.address, "transposerInput0", "input transposer address")
    S.assertEqual(mtSession.input.side, 1, "input transposer side")
    S.assertEqual(mtSession.input.size, mtWorld.inputSize, "input transposer size")
  end

  do
    local mtWorld = multiTransposerWorld(true)
    local mtSession, mtError = build(mtWorld):resolve(configFor(mtWorld))
    S.assertTrue(mtSession ~= nil, tostring(mtError))
    S.assertEqual(mtSession.table.transport, "transposer", "table priority")
    S.assertEqual(mtSession.input.transport, "transposer", "input priority")
  end

  do
    local combinedWorld = S.newWorld({
      inventoryAddresses = {},
      extraTransposers = {
        {
          address = "transposerCombined0",
          sides = {
            [1] = { source = "table" },
            [2] = { source = "input" },
          },
        },
      },
    })
    local combinedSession, combinedError =
      build(combinedWorld):resolve(configFor(combinedWorld))
    S.assertTrue(combinedSession ~= nil, tostring(combinedError))
    S.assertEqual(combinedSession.table.address, "transposerCombined0", "combined table address")
    S.assertEqual(combinedSession.table.side, 1, "combined table side")
    S.assertEqual(combinedSession.input.address, "transposerCombined0", "combined input address")
    S.assertEqual(combinedSession.input.side, 2, "combined input side")
  end

  do
    local mtWorld = multiTransposerWorld(false)
    local _, notAltar = build(mtWorld):resolve({
      transposerAddress = "transposerTable0",
      altarSide = mtWorld.altarSide,
      sampleSide = mtWorld.sampleSide,
    })
    S.assertContains(tostring(notAltar), "not a Blood Altar", "non-altar transposer rejected")
  end

  do
    local multiAltarWorld = S.newWorld({
      extraTransposers = {
        {
          address = "transposerAltar0",
          sides = { [1] = { source = "altar" } },
        },
      },
    })
    local _, multipleAltars =
      build(multiAltarWorld):resolve(configFor(multiAltarWorld))
    S.assertContains(
      tostring(multipleAltars),
      "Multiple Transposers see a Blood Altar",
      "multiple altar transposers rejected"
    )
  end

  local inventoryNamedWorld = S.newWorld({ transposerAltarName = "TEAltar" })
  local inventoryNamedSides = build(inventoryNamedWorld):listTransposerSides("transposer0")
  S.assertTrue(
    inventoryNamedSides[inventoryNamedWorld.altarSide + 1].isAltar,
    "TEAltar inventory name accepted"
  )
  S.assertEqual(
    build(inventoryNamedWorld):findAltarSide(inventoryNamedSides),
    inventoryNamedWorld.altarSide,
    "TEAltar side detected"
  )

  local _, missingTransposer = hardware:resolve({})
  S.assertContains(tostring(missingTransposer), "Transposer", "missing transposer")

  local _, badTransposer = hardware:resolve({
    transposerAddress = "missing",
    altarSide = 3,
    sampleSide = 2,
  })
  S.assertContains(tostring(badTransposer), "Cannot access", "bad transposer")

  local _, missingAltar = hardware:resolve({
    transposerAddress = "transposer0",
    sampleSide = 2,
  })
  S.assertContains(tostring(missingAltar), "Blood Altar side", "missing altar side")

  local _, wrongAltar = hardware:resolve({
    transposerAddress = "transposer0",
    altarSide = world.sampleSide,
    sampleSide = world.altarSide,
  })
  S.assertContains(tostring(wrongAltar), "not a Blood Altar", "wrong altar side")

  local _, missingSample = hardware:resolve({
    transposerAddress = "transposer0",
    altarSide = world.altarSide,
  })
  S.assertContains(tostring(missingSample), "sample container side", "missing sample side")

  local _, sameSides = hardware:resolve({
    transposerAddress = "transposer0",
    altarSide = world.altarSide,
    sampleSide = world.altarSide,
  })
  S.assertContains(tostring(sameSides), "must be different", "same sides")

  local _, emptySample = hardware:resolve({
    transposerAddress = "transposer0",
    altarSide = world.altarSide,
    sampleSide = 0,
  })
  S.assertContains(tostring(emptySample), "no usable inventory", "empty sample side")

  local noTableWorld = S.newWorld()
  noTableWorld.inventoryAddresses = { noTableWorld.inputAddress }
  local _, noTable = build(noTableWorld):resolve(configFor(noTableWorld))
  S.assertContains(tostring(noTable), "alchemy table", "missing table")

  local noInventoriesWorld = S.newWorld()
  noInventoriesWorld.inventoryAddresses = {}
  local _, noInventories = build(noInventoriesWorld):resolve(
    configFor(noInventoriesWorld)
  )
  S.assertContains(
    tostring(noInventories),
    "alchemy table",
    "no table source error"
  )
  S.assertContains(
    tostring(noInventories),
    "found 0",
    "no table source count"
  )

  local twoInputsWorld = S.newWorld({
    extraInventories = {
      { address = "extra0", name = "container.chest", size = 27 },
    },
  })
  local _, twoInputs = build(twoInputsWorld):resolve(configFor(twoInputsWorld))
  S.assertContains(tostring(twoInputs), "input container", "two input containers")
  S.assertContains(tostring(twoInputs), "found 2", "two input count")

  local altarAdapterWorld = S.newWorld({
    extraInventories = {
      { address = "altarAdapter0", name = "TEAltar", size = 1 },
    },
  })
  local altarAdapterInventories =
    build(altarAdapterWorld):listInventoryComponents()
  S.assertEqual(
    #altarAdapterInventories.inputs,
    1,
    "Adapter-exposed altar is not an input"
  )
  S.assertTrue(
    build(altarAdapterWorld):resolve(configFor(altarAdapterWorld)) ~= nil,
    "extra altar Adapter does not block save"
  )

  local twoTablesWorld = S.newWorld({
    extraInventories = {
      { address = "extra1", name = "aw.TEWritingTable", size = 7 },
    },
  })
  local _, twoTables = build(twoTablesWorld):resolve(configFor(twoTablesWorld))
  S.assertContains(tostring(twoTables), "alchemy table", "two tables")
  S.assertContains(tostring(twoTables), "found 2", "two table count")

  local twoAltarsWorld = S.newWorld({
    extraSides = {
      [1] = {
        name = "tile.bloodAltar",
        size = 1,
        slots = {},
      },
    },
  })
  local twoAltarSides = build(twoAltarsWorld):listTransposerSides("transposer0")
  S.assertEqual(
    build(twoAltarsWorld):findAltarSide(twoAltarSides),
    nil,
    "two altars are ambiguous"
  )

  local twoSamplesWorld = S.newWorld({
    extraSides = {
      [1] = {
        name = "tile.chest",
        size = 27,
        slots = {},
      },
    },
  })
  local twoSampleSides = build(twoSamplesWorld):listTransposerSides("transposer0")
  S.assertEqual(
    build(twoSamplesWorld):findSampleSide(twoSampleSides, world.altarSide),
    nil,
    "two sample containers are ambiguous"
  )

  local downInputWorld = S.newWorld({
    extraSides = {
      [0] = {
        name = "tile.chest",
        size = 27,
        slots = {},
      },
    },
  })
  local downInputSides = build(downInputWorld):listTransposerSides("transposer0")
  S.assertEqual(
    build(downInputWorld):findSampleSide(downInputSides, downInputWorld.altarSide),
    downInputWorld.sampleSide,
    "input container below altar Transposer is not the sample side"
  )

  local withTableSide = S.newWorld({
    extraSides = {
      [1] = {
        name = "tile.blockWritingTable",
        size = 7,
        slots = {},
      },
    },
  })
  local withTableSides = build(withTableSide):listTransposerSides("transposer0")
  S.assertTrue(withTableSides[2].isTable, "transposer table side detected")
  S.assertEqual(
    build(withTableSide):findSampleSide(withTableSides, withTableSide.altarSide),
    withTableSide.sampleSide,
    "transposer table side is not a sample container"
  )

  local withCaseSide = S.newWorld({
    extraSides = {
      [1] = {
        name = "tile.oc.case3",
        size = 10,
        slots = {},
      },
    },
  })
  local withCaseSides = build(withCaseSide):listTransposerSides("transposer0")
  S.assertTrue(withCaseSides[2].isComputer, "transposer case side detected")
  S.assertEqual(
    build(withCaseSide):findSampleSide(withCaseSides, withCaseSide.altarSide),
    withCaseSide.sampleSide,
    "transposer case side is not a sample container"
  )

  locale:set("zh")
  local _, zhTransposerError = hardware:resolve({})
  S.assertContains(tostring(zhTransposerError), "转运器", "localized hardware error")
end
