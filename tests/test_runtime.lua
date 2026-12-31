-- Runtime tests
local Locale = require("alchemy_locale")
local Inventory = require("alchemy_inventory")
local Hardware = require("alchemy_hardware")
local Config = require("alchemy_config")
local Runtime = require("alchemy_runtime")
local RecipeBook = require("alchemy_recipes")
local C = require("alchemy_constants")

return function(S)
  local book = assert(RecipeBook.new(require("recipes")))
  local r006 = book:getById("r006")

  local function baseConfig()
    return {
      language = "en",
      transposerAddress = "transposer0",
      altarSide = 3,
      sampleSide = 2,
      pollTicks = 10,
    }
  end

  local function forbiddenSetup()
    local setup = { calls = 0 }
    function setup:runConfigForm()
      self.calls = self.calls + 1
      error("setup unexpectedly opened")
    end
    return setup
  end

  local function setupStub(newConfig, newSession)
    local setup = { calls = 0 }
    function setup:runConfigForm(currentConfig, notice, openLanguage)
      self.calls = self.calls + 1
      self.previousConfig = currentConfig
      self.notice = notice
      self.openLanguage = openLanguage
      return newConfig, newSession
    end
    return setup
  end

  local function harness(options)
    options = options or {}
    local locale = Locale.new()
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
    if options.config then
      local saved, saveError = config:save(options.config)
      S.assertTrue(saved, tostring(saveError))
    end
    local state = { running = true }
    local event = S.newFakeEvent(options.events or {})
    local term = S.newFakeTerm(50, 16)
    local screen = {
      calls = 0,
      states = {},
    }
    function screen:draw(controllerState)
      self.calls = self.calls + 1
      self.states[#self.states + 1] = {
        phase = controllerState.phase,
        error = controllerState.error,
        product = controllerState.product,
        activeRecipeId = controllerState.activeRecipeId,
        targetRecipeId = controllerState.targetRecipeId,
        tag = controllerState.tag,
      }
    end
    local runtime = Runtime.new({
      locale = locale,
      term = term,
      event = event,
      state = state,
      config = config,
      hardware = hardware,
      setup = options.setup or forbiddenSetup(),
      screen = screen,
      recipes = book,
      inventory = inventory,
      controllerFactory = options.controllerFactory,
    })
    return {
      runtime = runtime,
      locale = locale,
      world = world,
      config = config,
      state = state,
      event = event,
      term = term,
      screen = screen,
    }
  end

  local function exitText(ctx)
    return table.concat(ctx.term.writes, "")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    S.addSample(world, r006, 4)
    local setup = forbiddenSetup()
    local ctx = harness({
      world = world,
      config = baseConfig(),
      setup = setup,
      events = {
        { "timer", "timer" },
        { "interrupted" },
      },
    })
    ctx.runtime:start()
    S.assertEqual(setup.calls, 0, "setup not opened with valid config")
    S.assertEqual(world.altarSlots[1].name, "minecraft:clay", "runtime placed sample")
    S.assertEqual(ctx.state.running, false, "runtime stopped")
    S.assertEqual(ctx.screen.calls, 2, "runtime drew twice")
    S.assertEqual(ctx.screen.states[2].phase, C.PHASE_READY, "runtime ready state")
    S.assertEqual(ctx.screen.states[2].product.item, "minecraft:clay", "runtime product")
    S.assertContains(exitText(ctx), "stopped", "runtime exit message")
  end

  do
    local world = S.newWorld()
    S.fillInput(world, r006)
    local newConfig = {
      language = "zh",
      transposerAddress = "transposer0",
      altarSide = 3,
      sampleSide = 2,
      pollTicks = 20,
    }
    local newSession = { tag = "second" }
    local setup = setupStub(newConfig, newSession)
    local controllers = {}
    local factory = function(session)
      local tag = session and session.tag or "initial"
      local controller = {
        tag = tag,
        updates = 0,
        retryCalls = 0,
      }
      function controller:update()
        self.updates = self.updates + 1
        return {
          phase = C.PHASE_READY,
          product = r006.output,
          tag = tag,
        }
      end
      function controller:retry()
        self.retryCalls = self.retryCalls + 1
      end
      controllers[#controllers + 1] = controller
      return controller
    end
    local ctx = harness({
      world = world,
      config = baseConfig(),
      setup = setup,
      events = {
        S.key("c", 99),
        { "interrupted" },
      },
      controllerFactory = factory,
    })
    ctx.runtime:start()
    S.assertEqual(setup.calls, 1, "c opens setup once")
    S.assertEqual(setup.openLanguage, false, "reconfigure does not auto-open language menu")
    S.assertEqual(setup.previousConfig.language, "en", "setup gets current config")
    S.assertContains(setup.notice, "saving", "reconfigure notice")
    S.assertEqual(#controllers, 2, "new controller installed")
    S.assertEqual(controllers[1].updates, 1, "old controller updated once")
    S.assertEqual(controllers[2].updates, 1, "new controller updated once")
    S.assertEqual(controllers[2].tag, "second", "new session used")
    S.assertEqual(ctx.locale:get(), "zh", "new language applied")
    S.assertEqual(ctx.state.config, newConfig, "new config kept")
    S.assertEqual(ctx.screen.states[#ctx.screen.states].tag, "second", "new controller drawn")
  end

  do
    local controller = {
      updates = 0,
      retryCalls = 0,
      failed = true,
    }
    function controller:update()
      self.updates = self.updates + 1
      if self.failed then
        return {
          phase = C.PHASE_ERROR,
          error = "input boom",
          product = nil,
          tag = "fake",
        }
      end
      return {
        phase = C.PHASE_READY,
        product = r006.output,
        tag = "fake",
      }
    end
    function controller:retry()
      self.retryCalls = self.retryCalls + 1
      self.failed = false
    end
    local setup = forbiddenSetup()
    local ctx = harness({
      config = baseConfig(),
      setup = setup,
      events = {
        S.key("r", 114),
        { "interrupted" },
      },
      controllerFactory = function()
        return controller
      end,
    })
    ctx.runtime:start()
    S.assertEqual(setup.calls, 0, "r does not open setup")
    S.assertEqual(controller.retryCalls, 1, "r called retry")
    S.assertEqual(controller.updates, 2, "updated after retry")
    S.assertEqual(ctx.screen.states[1].phase, C.PHASE_ERROR, "error drawn first")
    S.assertEqual(ctx.screen.states[2].phase, C.PHASE_READY, "recovered state drawn")
  end

  do
    local controller = {
      updates = 0,
    }
    function controller:update()
      self.updates = self.updates + 1
      return { phase = C.PHASE_WAITING_INPUT, tag = "fake" }
    end
    function controller:retry()
      error("retry should not be called")
    end
    local ctx = harness({
      config = baseConfig(),
      events = {
        S.key("\3", 3),
      },
      controllerFactory = function()
        return controller
      end,
    })
    ctx.runtime:start()
    S.assertEqual(ctx.state.running, false, "Ctrl+C stops loop")
    S.assertEqual(controller.updates, 1, "one update before exit")
    S.assertContains(exitText(ctx), "stopped", "Ctrl+C exit message")
  end

  do
    local newConfig = baseConfig()
    local newSession = { tag = "from-setup" }
    local setup = setupStub(newConfig, newSession)
    local controller = {
      updates = 0,
    }
    function controller:update()
      self.updates = self.updates + 1
      return { phase = C.PHASE_READY, product = r006.output, tag = "fake" }
    end
    function controller:retry() end
    local ctx = harness({
      setup = setup,
      events = {
        { "interrupted" },
      },
      controllerFactory = function()
        return controller
      end,
    })
    ctx.runtime:start()
    S.assertEqual(setup.calls, 1, "setup opened for missing config")
    S.assertEqual(setup.openLanguage, true, "first-run language menu requested")
    S.assertContains(setup.notice, "initial setup", "startup notice")
    S.assertEqual(ctx.state.config, newConfig, "setup config installed")
    S.assertEqual(controller.updates, 1, "loop ran after setup")
    S.assertEqual(ctx.screen.calls, 1, "screen drew after setup")
  end
end
