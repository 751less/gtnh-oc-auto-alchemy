-- Runtime screen: status and current recipe product
local C = require("alchemy_constants")
local Screen = {}

function Screen.new(options)
  options = options or {}
  local self = {}
  local locale = options.locale
  local text = options.text
  local view = options.view
  local term = options.term or require("term")
  local UI_COLOR = C.UI_COLOR

  local t = function(...)
    return locale:t(...)
  end

  local STATUS_COLORS = {
    [C.PHASE_STARTING] = UI_COLOR.lightGray,
    [C.PHASE_PROCESSING] = UI_COLOR.cyan,
    [C.PHASE_WAITING_TABLE] = UI_COLOR.cyan,
    [C.PHASE_WAITING_INPUT] = UI_COLOR.yellow,
    [C.PHASE_WAITING_RECIPE] = UI_COLOR.yellow,
    [C.PHASE_WAITING_SAMPLE] = UI_COLOR.yellow,
    [C.PHASE_READY] = UI_COLOR.green,
    [C.PHASE_ERROR] = UI_COLOR.red,
  }

  local function productText(product)
    if type(product) ~= "table" or type(product.item) ~= "string" then
      return t("none")
    end
    local value = product.item
    if type(product.damage) == "number" and product.damage ~= 0 then
      value = value .. "@" .. tostring(product.damage)
    end
    if type(product.count) == "number" and product.count > 1 then
      value = value .. " ×" .. tostring(product.count)
    end
    return value
  end

  local function statusText(state)
    local phase = state and state.phase or C.PHASE_STARTING
    if phase == C.PHASE_ERROR then
      return t("status_error", {
        detail = state and state.error or t("none"),
      })
    end
    local key = "status_" .. tostring(phase)
    local value = t(key)
    if value == key then
      return t("status_error", {
        detail = tostring(phase),
      })
    end
    return value
  end

  local function draw(state)
    local width, height, offsetX, offsetY = term.getViewport()
    width = width or 50
    height = height or 16
    local originX = (offsetX or 0) + 1
    local originY = (offsetY or 0) + 1
    local phase = state and state.phase or C.PHASE_STARTING
    local statusColor = STATUS_COLORS[phase] or UI_COLOR.white

    local cols = 0
    local rows = {}
    local function addLines(label, value, color, maxLines)
      if maxLines <= 0 then
        return
      end
      local wrapped = text:wrap(label .. t("colon") .. value, width, maxLines)
      for _, line in ipairs(wrapped) do
        cols = cols + 1
        rows[cols] = { text = line, color = color }
      end
    end

    local statusMax = math.max(1, height - 1)
    addLines(t("label_status"), statusText(state), statusColor, statusMax)
    local productMax = height - cols
    if productMax > 0 then
      addLines(
        t("label_product"),
        productText(state and state.product),
        UI_COLOR.white,
        productMax
      )
    end

    view:draw(rows, width, height, originX, originY)
  end

  self.draw = function(_, ...)
    return draw(...)
  end
  return self
end

return Screen
