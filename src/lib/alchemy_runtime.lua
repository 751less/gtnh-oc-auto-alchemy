-- Runtime event loop and configuration lifecycle

local C = require("alchemy_constants")
local Keys = require("alchemy_keys")
local Controller = require("alchemy_controller")
local Redstone = require("alchemy_redstone")
local Runtime = {}

function Runtime.new(options)
  local self = {}
  local locale = options.locale
  local term = options.term or require("term")
  local event = options.event or require("event")
  local state = options.state
  local config = options.config
  local hardware = options.hardware
  local setup = options.setup
  local screen = options.screen
  local recipes = options.recipes
  local inventory = options.inventory
  local customFactory = options.controllerFactory
  local redstone = options.redstone or Redstone.new()

  local controller = nil

  local t = function(...)
    return locale:t(...)
  end

  local function signalConfigure(config)
    pcall(redstone.configure, redstone, config)
  end

  local function signalSetActive(active)
    pcall(redstone.setActive, redstone, active)
  end

  local function signalOff()
    pcall(redstone.off, redstone)
  end

  local function createController(sessionObject)
    if customFactory then
      return customFactory(sessionObject)
    end
    return Controller.new({
      locale = locale,
      recipes = recipes,
      inventory = inventory,
      session = sessionObject,
    })
  end

  local function installSession(sessionObject)
    controller = createController(sessionObject)
  end

  local function exitScreen()
    local gpu = term.gpu()
    gpu.setBackground(C.UI_COLOR.black)
    gpu.setForeground(C.UI_COLOR.white)
    term.clear()
    term.setCursor(1, 1)
    term.setCursorBlink(true)
    term.write(t("exit_message"))
  end

  local function runLoop()
    while state.running do
      local controllerState = controller:update()
      signalSetActive(controllerState and controllerState.batchActive == true)
      screen:draw(controllerState)

      local packet = table.pack(
        event.pull(state.config.pollTicks / C.TICKS_PER_SECOND)
      )
      if packet[1] == "interrupted" or packet[1] == "shutdown" then
        state.running = false
      elseif packet[1] == "key_down" then
        local char = packet[3]
        if Keys.isControlC(char) then
          state.running = false
        elseif Keys.matchesLetter(char, "c") then
          signalOff()
          local newConfig, newSession = setup:runConfigForm(
            state.config,
            t("reconfigure_notice"),
            false
          )
          if newConfig and newSession then
            state.config = newConfig
            locale:set(newConfig.language)
            installSession(newSession)
            signalConfigure(newConfig)
          end
        elseif Keys.matchesLetter(char, "r") then
          controller:retry()
        end
      end
    end
  end

  local function start()
    local configExists = config:exists()
    local loadedConfig, loadError = nil, nil
    if configExists then
      loadedConfig, loadError = config:load()
    end

    local working = loadedConfig or config:defaultConfig()
    locale:set(working.language)

    signalConfigure(working)

    local resolvedSession, resolveError = nil, nil
    if loadedConfig then
      resolvedSession, resolveError = hardware:resolve(loadedConfig)
    end

    if not resolvedSession then
      local notice
      if loadError then
        notice = loadError
      elseif resolveError then
        notice = resolveError
      else
        notice = t("startup_notice")
      end
      local newConfig, newSession = setup:runConfigForm(
        working,
        notice,
        not configExists
      )
      if not newConfig then
        signalOff()
        exitScreen()
        return
      end
      working = newConfig
      resolvedSession = newSession
      locale:set(working.language)
      signalConfigure(working)
    end

    state.config = working
    installSession(resolvedSession)
    local loopOk, loopError = pcall(runLoop)
    signalOff()
    if not loopOk then
      pcall(exitScreen)
      error(loopError, 0)
    end
    exitScreen()
  end

  self.start = function(_)
    return start()
  end
  return self
end

return Runtime
