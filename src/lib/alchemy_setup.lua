-- First-run and reconfigure setup screen
local C = require("alchemy_constants")
local Keys = require("alchemy_keys")
local Redstone = require("alchemy_redstone")
local Setup = {}

function Setup.new(options)
  options = options or {}
  local self = {}
  local locale = options.locale
  local text = options.text
  local view = options.view
  local state = options.state
  local term = options.term or require("term")
  local event = options.event or require("event")
  local hardware = options.hardware
  local config = options.config
  local dialogs = options.dialogs
  local redstone = options.redstone or Redstone.new()
  local UI_COLOR = C.UI_COLOR

  local FIELD_LANGUAGE = 1
  local FIELD_SAMPLE = 2
  local FIELD_RITUAL_INPUT = 3
  local FIELD_EXTERNAL_INPUT = 4
  local FIELD_REDSTONE = 5
  local FIELD_POLL = 6
  local FIELD_SAVE = 7
  local FIELD_CANCEL = 8
  local FIELD_COUNT = 8

  local ROLE_UI = {
    sampleSide = {
      sideKey = "sampleSide",
      titleKey = "select_sample_side",
      emptyKey = "setup_no_sample_side",
    },
    ritualInputSide = {
      sideKey = "ritualInputSide",
      titleKey = "select_ritual_input",
      emptyKey = "setup_no_input_side",
    },
    externalInputSide = {
      sideKey = "externalInputSide",
      titleKey = "select_external_input",
      emptyKey = "setup_no_input_side",
    },
  }

  local sidesCache = {}

  local t = function(...)
    return locale:t(...)
  end

  local function copyConfig(cfg)
    local copy = {}
    for key, value in pairs(cfg or {}) do
      copy[key] = value
    end
    return copy
  end

  local function slotsText(count)
    if count == 1 then
      return t("inventory_slots_one")
    end
    return t("inventory_slots_many", { count = count })
  end

  local function sideName(side)
    return t("side_" .. (C.SIDE_NAMES[side] or "down"))
  end

  local function sideLabel(side)
    return sideName(side) .. "(" .. tostring(side) .. ")"
  end

  local function redstoneLabel(address, side)
    return "[" .. address:sub(1, 8) .. "] " .. sideLabel(side)
  end

  local function sideText(side, sides)
    if type(side) ~= "number" then
      return t("not_selected")
    end
    local base = sideLabel(side)
    local info = sides and sides[side + 1] or nil
    if info and info.hasInventory then
      return base .. "  " .. info.name .. "  " .. slotsText(info.size)
    end
    return base .. "  " .. t("no_inventory")
  end

  local function redstoneText(cfg)
    local address = cfg and cfg.redstoneAddress
    local side = cfg and cfg.redstoneSide
    if type(address) ~= "string" or address == ""
        or type(side) ~= "number" then
      return t("redstone_off")
    end
    return redstoneLabel(address, side)
  end

  local function sidesForAddress(address)
    if type(address) ~= "string" then
      return nil
    end
    local cached = sidesCache[address]
    if cached ~= nil then
      return cached or nil
    end
    local sides = hardware:listTransposerSides(address)
    if not sides then
      return nil
    end
    sidesCache[address] = sides
    return sides
  end

  local function clearSidesCache()
    for address in pairs(sidesCache) do
      sidesCache[address] = nil
    end
  end

  local function allTransposers()
    local result = {}
    local addresses = hardware:listTransposerAddresses() or {}
    for _, address in ipairs(addresses) do
      local sides = sidesForAddress(address)
      if sides then
        result[#result + 1] = {
          address = address,
          sides = sides,
        }
      end
    end
    return result
  end

  local function altarCandidates()
    local found = {}
    for _, entry in ipairs(allTransposers()) do
      for _, info in ipairs(entry.sides) do
        if info.isAltar then
          found[#found + 1] = {
            address = entry.address,
            sides = entry.sides,
            side = info.side,
          }
        end
      end
    end
    return found
  end

  local function uniqueAltar()
    local altars = altarCandidates()
    if #altars == 1 then
      return altars[1], 1
    end
    return nil, #altars
  end

  local function autoAltarError()
    local altars = altarCandidates()
    if #altars == 0 then
      return t("config_error_altar_not_found")
    elseif #altars > 1 then
      return t("config_error_altar_multiple")
    end
    return nil
  end

  local function normalize(working)
    if not locale.supported[working.language] then
      working.language = locale.default
    end
    if not C.isInteger(working.pollTicks)
        or working.pollTicks < C.MIN_POLL_TICKS
        or working.pollTicks > C.MAX_POLL_TICKS then
      working.pollTicks = C.DEFAULT_POLL_TICKS
    end
  end

  local function fieldLines(working, selectedField, altarSides)
    local pollLabel = working.pollTicks == 1
        and t("field_poll_one")
      or t("field_poll", { ticks = working.pollTicks })
    local fields = {
      t("field_language", {
        language = locale.names[working.language] or tostring(working.language),
      }),
      t("field_sample", {
        value = sideText(working.sampleSide, altarSides),
      }),
      t("field_ritual_input", {
        value = sideText(working.ritualInputSide, altarSides),
      }),
      t("field_external_input", {
        value = sideText(working.externalInputSide, altarSides),
      }),
      t("field_redstone", {
        value = redstoneText(working),
      }),
      pollLabel,
      t("field_save"),
      t("field_cancel"),
    }
    local lines = {}
    for index, label in ipairs(fields) do
      local selected = index == selectedField
      lines[index] = {
        text = (selected and "> " or "  ") .. label,
        color = selected and UI_COLOR.white or UI_COLOR.lightGray,
      }
    end
    return lines
  end

  local function drawForm(working, selectedField, noticeText)
    local width, height, offsetX, offsetY = term.getViewport()
    width = width or 50
    height = height or 16
    local originX = (offsetX or 0) + 1
    local originY = (offsetY or 0) + 1
    local altar = uniqueAltar()
    local altarSides = altar and altar.sides
    local lines = {}

    local function addLine(value, color)
      lines[#lines + 1] = {
        text = value or "",
        color = color or UI_COLOR.white,
      }
    end

    addLine(t("setup_title"), UI_COLOR.yellow)
    addLine(t("setup_config_file", { name = config:fileName() }), UI_COLOR.lightGray)
    addLine("")
    local noticeLines = text:wrap(noticeText or "", width, 2)
    addLine(noticeLines[1] or "", UI_COLOR.yellow)
    addLine(noticeLines[2] or "", UI_COLOR.yellow)
    addLine("")
    for _, line in ipairs(fieldLines(working, selectedField, altarSides)) do
      addLine(line.text, line.color)
    end
    addLine("")
    local helpLines = text:wrap(t("setup_help"), width, 1)
    addLine(helpLines[1] or "", UI_COLOR.gray)

    view:draw(lines, width, height, originX, originY)
  end

  local function runConfigForm(initialConfig, noticeText, openLanguageMenu)
    if not state.running then
      return nil
    end
    clearSidesCache()
    local working = copyConfig(initialConfig or config:defaultConfig())
    normalize(working)
    local initialLanguage = working.language
    locale:set(initialLanguage)

    local selectedField = FIELD_LANGUAGE
    local notice = ""
    local autoError = autoAltarError()
    if autoError then
      notice = autoError
    else
      local base = noticeText or ""
      if base == ""
          or base == t("startup_notice")
          or base == t("reconfigure_notice") then
        notice = base
        if notice ~= "" then
          notice = notice .. " "
        end
        notice = notice .. t("setup_auto_notice")
      else
        notice = base
      end
    end
    local function cancel()
      locale:set(initialLanguage)
      return nil
    end

    local function showMenu(title, items, initialIndex)
      local chosen = dialogs:menu(title, items, initialIndex)
      view:reset()
      return chosen
    end

    local function chooseLanguage()
      local items = {}
      local initial = 1
      for index, code in ipairs(locale.order) do
        items[#items + 1] = {
          label = locale.names[code],
          value = code,
        }
        if code == working.language then
          initial = index
        end
      end
      local chosen = showMenu(t("select_language"), items, initial)
      if chosen ~= nil then
        working.language = chosen
        locale:set(chosen)
        notice = ""
      end
    end

    local function chooseRole(spec)
      clearSidesCache()
      local altar, count = uniqueAltar()
      if count == 0 then
        notice = t("config_error_altar_not_found")
        return
      elseif count > 1 then
        notice = t("config_error_altar_multiple")
        return
      end
      local items = {}
      local initial = 1
      for _, side in ipairs(C.SIDE_ORDER) do
        local info = altar.sides[side + 1]
        if C.isOrdinaryInventory(info) then
          items[#items + 1] = {
            label = sideText(side, altar.sides),
            value = side,
          }
          if side == working[spec.sideKey] then
            initial = #items
          end
        end
      end
      if #items == 0 then
        notice = t(spec.emptyKey)
        return
      end
      local chosen = showMenu(t(spec.titleKey), items, initial)
      if chosen ~= nil then
        working[spec.sideKey] = chosen
        notice = ""
      end
    end

    local function chooseRedstone()
      local addresses = redstone:listAddresses()
      if not addresses then
        addresses = {}
      end
      if #addresses == 0 then
        notice = t("setup_no_redstone_ports")
      end
      local items = {
        { label = t("redstone_off"), value = false },
      }
      local initial = 1
      for _, address in ipairs(addresses) do
        for _, side in ipairs(C.SIDE_ORDER) do
          items[#items + 1] = {
            label = redstoneLabel(address, side),
            value = {
              address = address,
              side = side,
            },
          }
          if address == working.redstoneAddress
              and side == working.redstoneSide then
            initial = #items
          end
        end
      end
      local chosen = showMenu(t("select_redstone"), items, initial)
      if chosen ~= nil then
        if chosen == false then
          working.redstoneAddress = nil
          working.redstoneSide = nil
        else
          working.redstoneAddress = chosen.address
          working.redstoneSide = chosen.side
        end
        notice = ""
      end
    end

    local function choosePoll()
      local chosen = dialogs:numberInput({
        title = t("input_poll_interval", {
          current = tostring(working.pollTicks or C.DEFAULT_POLL_TICKS),
          min = C.MIN_POLL_TICKS,
          max = C.MAX_POLL_TICKS,
        }),
        min = C.MIN_POLL_TICKS,
        max = C.MAX_POLL_TICKS,
        invalid = t("poll_invalid", {
          min = C.MIN_POLL_TICKS,
          max = C.MAX_POLL_TICKS,
        }),
      })
      view:reset()
      if chosen ~= nil then
        working.pollTicks = chosen
        notice = ""
      end
    end

    local function save()
      clearSidesCache()
      local session, resolveError = hardware:resolve(working)
      if not session then
        notice = resolveError or t("startup_notice")
        return nil
      end
      local saved, saveError = config:save(working)
      if not saved then
        notice = t("save_config_failed", {
          reason = saveError,
        })
        return nil
      end
      locale:set(working.language)
      return working, session
    end

    if openLanguageMenu then
      drawForm(working, selectedField, notice)
      chooseLanguage()
      if not state.running then
        return cancel()
      end
    end

    while state.running do
      drawForm(working, selectedField, notice)
      local packet = table.pack(event.pull())
      if packet[1] == "interrupted" then
        state.running = false
        return cancel()
      end
      if packet[1] == "key_down" then
        if Keys.isControlC(packet[3]) then
          state.running = false
          return cancel()
        end
        local action = Keys.menuAction(packet[3], packet[4])
        if action == "escape" then
          return cancel()
        elseif action == "up" then
          selectedField = selectedField - 1
          if selectedField < 1 then
            selectedField = FIELD_COUNT
          end
        elseif action == "down" then
          selectedField = selectedField + 1
          if selectedField > FIELD_COUNT then
            selectedField = 1
          end
        elseif action == "enter" then
          if selectedField == FIELD_LANGUAGE then
            chooseLanguage()
          elseif selectedField == FIELD_SAMPLE then
            chooseRole(ROLE_UI.sampleSide)
          elseif selectedField == FIELD_RITUAL_INPUT then
            chooseRole(ROLE_UI.ritualInputSide)
          elseif selectedField == FIELD_EXTERNAL_INPUT then
            chooseRole(ROLE_UI.externalInputSide)
          elseif selectedField == FIELD_REDSTONE then
            chooseRedstone()
          elseif selectedField == FIELD_POLL then
            choosePoll()
          elseif selectedField == FIELD_SAVE then
            local savedConfig, session = save()
            if savedConfig then
              return savedConfig, session
            end
          elseif selectedField == FIELD_CANCEL then
            return cancel()
          end
        end
      end
    end

    return cancel()
  end

  self.runConfigForm = function(_, ...)
    return runConfigForm(...)
  end
  return self
end

return Setup
