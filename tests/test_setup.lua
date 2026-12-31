-- Setup tests
local Locale = require("alchemy_locale")
local Text = require("alchemy_text")
local Inventory = require("alchemy_inventory")
local Hardware = require("alchemy_hardware")
local Config = require("alchemy_config")
local Dialogs = require("alchemy_dialogs")
local Setup = require("alchemy_setup")
local C = require("alchemy_constants")

return function(S)
  local KEY_ENTER = C.KEY_ENTER
  local KEY_DOWN = C.KEY_DOWN
  local KEY_UP = C.KEY_UP
  local KEY_ESCAPE = C.KEY_ESCAPE

  local function enter()
    return S.key("\r", KEY_ENTER)
  end
  local function down()
    return S.key("", KEY_DOWN)
  end
  local function up()
    return S.key("", KEY_UP)
  end
  local function escape()
    return S.key("\27", KEY_ESCAPE)
  end
  local function ctrlC()
    return S.key("\3", 3)
  end

  local function newSetup(options)
    options = options or {}
    local locale = Locale.new()
    local text = Text.new(locale)
    local view = S.newFakeView()
    local term = S.newFakeTerm(50, 16)
    local world = options.world or S.newWorld()
    local inventory = Inventory.new({ locale = locale })
    local hardware = Hardware.new({
      component = world.component,
      inventory = inventory,
      locale = locale,
    })
    local fs = options.fs or S.newFakeFS()
    local config = Config.new({
      locale = locale,
      filesystem = fs,
      path = "/home/alchemy.cfg",
    })
    local state = { running = true }
    local event = S.newFakeEvent(options.events or {})
    local dialogs = Dialogs.new({
      state = state,
      locale = locale,
      text = text,
      term = term,
      event = event,
    })
    local setup = Setup.new({
      state = state,
      locale = locale,
      text = text,
      view = view,
      term = term,
      event = event,
      hardware = hardware,
      config = config,
      dialogs = dialogs,
    })
    return {
      locale = locale,
      view = view,
      term = term,
      world = world,
      fs = fs,
      config = config,
      state = state,
      event = event,
      setup = setup,
    }
  end

  local function formSaveEvents()
    return { enter(), down(), down(), down(), down(), down(), enter() }
  end

  do
    local ctx = newSetup({ events = formSaveEvents() })
    local cfg, session = ctx.setup:runConfigForm(
      ctx.config:defaultConfig(),
      "Complete the initial setup",
      true
    )
    S.assertTrue(cfg ~= nil, "first run config returned")
    S.assertTrue(session ~= nil, "first run session returned")
    S.assertEqual(cfg.language, "en", "first run language")
    S.assertEqual(cfg.transposerAddress, "transposer0", "first run transposer")
    S.assertEqual(cfg.altarSide, 3, "first run altar side")
    S.assertEqual(cfg.sampleSide, 2, "first run sample side")
    S.assertEqual(cfg.pollTicks, 10, "first run poll ticks")
    S.assertTrue(ctx.fs.exists("/home/alchemy.cfg"), "first run config saved")
    S.assertEqual(ctx.locale:get(), "en", "first run locale")
    S.assertTrue(ctx.view.lines[1].text:find("Ballad of Alchemy Setup", 1, true), "English form title")
    S.assertTrue(ctx.event.pulls >= 6, "keyboard events consumed")
  end

  do
    local events = { down(), enter() }
    for _, event in ipairs({ down(), down(), down(), down(), down(), enter() }) do
      events[#events + 1] = event
    end
    local ctx = newSetup({ events = events })
    local cfg, session = ctx.setup:runConfigForm(
      ctx.config:defaultConfig(),
      "Complete the initial setup",
      true
    )
    S.assertTrue(cfg ~= nil, "zh config returned")
    S.assertTrue(session ~= nil, "zh session returned")
    S.assertEqual(cfg.language, "zh", "zh language")
    S.assertEqual(ctx.locale:get(), "zh", "zh locale")
    S.assertContains(ctx.view.lines[1].text, "炼金之谣设置", "Chinese form title")
    local loaded = ctx.config:load()
    S.assertEqual(loaded.language, "zh", "zh persisted")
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
    local ctx = newSetup({ world = world, events = formSaveEvents() })
    local cfg, session = ctx.setup:runConfigForm(
      ctx.config:defaultConfig(),
      "Complete the initial setup",
      true
    )
    S.assertTrue(cfg ~= nil, "multi transposer config returned")
    S.assertTrue(session ~= nil, "multi transposer session returned")
    S.assertEqual(cfg.transposerAddress, "transposer0", "altar transposer selected")
    S.assertEqual(cfg.altarSide, 3, "multi transposer altar side")
    S.assertEqual(cfg.sampleSide, 2, "multi transposer sample side")
    S.assertEqual(session.table.transport, "transposer", "multi transposer table")
    S.assertEqual(session.table.address, "transposerTable0", "multi table address")
    S.assertEqual(session.input.transport, "transposer", "multi transposer input")
    S.assertEqual(session.input.address, "transposerInput0", "multi input address")
  end

  do
    local world = S.newWorld({
      inventoryAddresses = {},
      extraSides = { [0] = { source = "input" } },
      extraTransposers = {
        {
          address = "tableTransposer0",
          sides = { [3] = { source = "table" } },
        },
      },
    })
    local ctx = newSetup({ world = world, events = formSaveEvents() })
    local cfg, session = ctx.setup:runConfigForm(
      ctx.config:defaultConfig(),
      "Complete the initial setup",
      true
    )
    S.assertTrue(cfg ~= nil, "down input config returned")
    S.assertTrue(session ~= nil, "down input session returned")
    S.assertEqual(cfg.sampleSide, world.sampleSide, "down input not chosen as sample")
    S.assertEqual(session.input.transport, "transposer", "down input transport")
    S.assertEqual(session.input.side, 0, "down input side")
    S.assertEqual(session.table.side, 3, "table transposer side")
  end

  do
    local world = S.newWorld({
      extraSides = {
        [1] = {
          name = "tile.oc.case3",
          size = 10,
          slots = {},
        },
      },
    })
    local ctx = newSetup({ world = world, events = formSaveEvents() })
    local cfg, session = ctx.setup:runConfigForm(
      ctx.config:defaultConfig(),
      "Complete the initial setup",
      true
    )
    S.assertTrue(cfg ~= nil, "case side config returned")
    S.assertTrue(session ~= nil, "case side session returned")
    S.assertEqual(cfg.sampleSide, 2, "case side ignored for sample auto-fill")
    S.assertEqual(cfg.altarSide, 3, "case side altar unchanged")
  end

  do
    local world = S.newWorld({
      extraTransposers = {
        {
          address = "transposerAltar0",
          sides = { [1] = { source = "altar" } },
        },
      },
    })
    local ctx = newSetup({ world = world, events = { escape() } })
    local cfg = ctx.setup:runConfigForm(
      ctx.config:defaultConfig(),
      "",
      false
    )
    S.assertEqual(cfg, nil, "multiple altars cancel")
    local visible = {}
    for _, line in ipairs(ctx.view.lines) do
      visible[#visible + 1] = line.text
    end
    S.assertContains(
      table.concat(visible, "\n"),
      "Multiple Transposers see a Blood Altar",
      "multiple altars notice"
    )
  end

  do
    local events = { enter() }
    events[#events + 1] = down()
    events[#events + 1] = down()
    events[#events + 1] = down()
    events[#events + 1] = down()
    events[#events + 1] = enter()
    events[#events + 1] = up()
    events[#events + 1] = enter()
    events[#events + 1] = down()
    events[#events + 1] = enter()
    local ctx = newSetup({ events = events })
    local cfg = ctx.setup:runConfigForm(
      ctx.config:defaultConfig(),
      "Complete the initial setup",
      true
    )
    S.assertTrue(cfg ~= nil, "poll config returned")
    S.assertEqual(cfg.pollTicks, 9, "poll ticks changed")
    S.assertEqual(ctx.config:load().pollTicks, 9, "poll ticks persisted")
  end

  do
    local ctx = newSetup({ events = { down(), enter(), escape() } })
    local cfg = ctx.setup:runConfigForm(
      ctx.config:defaultConfig(),
      "Complete the initial setup",
      true
    )
    S.assertEqual(cfg, nil, "cancel returns nil")
    S.assertTrue(not ctx.fs.exists("/home/alchemy.cfg"), "cancel does not save")
    S.assertEqual(ctx.locale:get(), "en", "cancel restores locale")
    S.assertTrue(ctx.state.running, "cancel keeps program running")
  end

  do
    local ctx = newSetup({ events = { ctrlC() } })
    local cfg = ctx.setup:runConfigForm(
      ctx.config:defaultConfig(),
      "Complete the initial setup",
      true
    )
    S.assertEqual(cfg, nil, "Ctrl+C returns nil")
    S.assertTrue(not ctx.state.running, "Ctrl+C stops running")
    S.assertTrue(not ctx.fs.exists("/home/alchemy.cfg"), "Ctrl+C does not save")
  end

  do
    local world = S.newWorld({
      extraInventories = {
        { address = "extra0", name = "container.chest", size = 27 },
      },
    })
    local events = { enter() }
    for _ = 1, 5 do
      events[#events + 1] = down()
    end
    events[#events + 1] = enter()
    events[#events + 1] = escape()
    local ctx = newSetup({ world = world, events = events })
    local cfg = ctx.setup:runConfigForm(
      ctx.config:defaultConfig(),
      "Complete the initial setup",
      true
    )
    S.assertEqual(cfg, nil, "failed save does not return config")
    S.assertTrue(not ctx.fs.exists("/home/alchemy.cfg"), "failed save writes nothing")
    local visible = {}
    for _, line in ipairs(ctx.view.lines) do
      visible[#visible + 1] = line.text
    end
    local screenText = table.concat(visible, "\n")
    S.assertContains(screenText, "Expected exactly one input container", "save error shown")
    S.assertContains(screenText, "found 2", "save error count")
  end

  do
    local fs = S.newFakeFS({
      ["/home/alchemy.cfg"] = table.concat({
        "version=1",
        "language=en",
        "transposerAddress=gone",
        "pollTicks=10",
      }, "\n"),
    })
    local events = {}
    for _ = 1, 5 do
      events[#events + 1] = down()
    end
    events[#events + 1] = enter()
    local ctx = newSetup({ fs = fs, events = events })
    local loaded = ctx.config:load()
    local cfg = ctx.setup:runConfigForm(loaded, "stale", false)
    S.assertTrue(cfg ~= nil, "stale config repaired")
    S.assertEqual(cfg.transposerAddress, "transposer0", "stale address replaced")
    S.assertEqual(cfg.altarSide, 3, "stale sides auto-filled")
    S.assertEqual(cfg.sampleSide, 2, "stale sample side auto-filled")
  end
end
