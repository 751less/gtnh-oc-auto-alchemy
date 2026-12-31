-- Screen tests
local Locale = require("alchemy_locale")
local Text = require("alchemy_text")
local Screen = require("alchemy_screen")
local RecipeBook = require("alchemy_recipes")
local C = require("alchemy_constants")

return function(S)
  local book = assert(RecipeBook.new(require("recipes")))
  local locale = Locale.new()
  local text = Text.new(locale)
  local view = S.newFakeView()
  local term = S.newFakeTerm(50, 16)
  local screen = Screen.new({
    locale = locale,
    text = text,
    view = view,
    term = term,
  })

  local function linesText()
    local parts = {}
    for index, line in ipairs(view.lines) do
      parts[index] = line.text
    end
    return table.concat(parts, "\n")
  end

  local function render(state)
    screen:draw(state)
    return view.lines
  end

  local r006 = book:getById("r006")
  local ready = render({
    phase = C.PHASE_READY,
    product = r006.output,
  })
  S.assertEqual(#ready, 2, "ready row count")
  S.assertEqual(
    ready[1].text,
    "Status: Ready; waiting for the alchemy table",
    "ready status"
  )
  S.assertEqual(ready[2].text, "Product: minecraft:clay ×4", "ready product")
  S.assertEqual(ready[1].color, C.UI_COLOR.green, "ready color")

  local waiting = render({
    phase = C.PHASE_WAITING_TABLE,
    product = book:getById("r001").output,
  })
  S.assertEqual(#waiting, 2, "waiting table row count")
  S.assertEqual(
    waiting[1].text,
    "Status: Waiting for the alchemy table to empty",
    "waiting table status"
  )
  S.assertEqual(waiting[2].text, "Product: minecraft:gunpowder ×2", "waiting product")
  S.assertEqual(waiting[1].color, C.UI_COLOR.cyan, "waiting table color")

  local empty = render({
    phase = C.PHASE_WAITING_INPUT,
    product = nil,
  })
  S.assertEqual(#empty, 2, "empty row count")
  S.assertEqual(empty[1].text, "Status: Waiting for input", "empty status")
  S.assertEqual(empty[2].text, "Product: none", "empty product")

  local partial = render({
    phase = C.PHASE_WAITING_RECIPE,
    product = nil,
  })
  S.assertEqual(partial[1].text, "Status: Waiting for a complete recipe", "partial status")
  S.assertEqual(partial[2].text, "Product: none", "partial product")

  local missing = render({
    phase = C.PHASE_WAITING_SAMPLE,
    product = book:getById("r060").output,
  })
  S.assertEqual(missing[1].text, "Status: Missing sample in the sample container", "missing status")
  S.assertEqual(missing[2].text, "Product: etfuturum:shulker_shell ×8", "missing product")

  local damaged = render({
    phase = C.PHASE_READY,
    product = book:getById("r050").output,
  })
  S.assertEqual(
    damaged[2].text,
    "Product: AWWayofTime:bloodMagicBaseItems@15 ×2",
    "damage and count product"
  )

  local errorView = render({
    phase = C.PHASE_ERROR,
    error = "Failed to read the input container: input boom",
    product = book:getById("r054").output,
  })
  local errorText = linesText()
  S.assertTrue(#errorView >= 3, "error wraps")
  S.assertContains(errorText, "Status: Error:", "error status prefix")
  S.assertContains(errorText, "input boom", "error detail")
  S.assertContains(errorText, "r retry", "retry hint")
  S.assertContains(errorText, "c reconfigure", "reconfigure hint")
  S.assertContains(errorText, "Product: AWWayofTime:bloodMagicBaseAlchemyItems", "error product")
  S.assertEqual(errorView[1].color, C.UI_COLOR.red, "error color")
  S.assertTrue(not errorText:find("Setup", 1, true), "no setup title")
  S.assertTrue(not errorText:find("Up/Down", 1, true), "no help footer")
  S.assertTrue(not errorText:find("Config", 1, true), "no config field")

  local active = render({
    phase = C.PHASE_WAITING_TABLE,
    product = book:getById("r001").output,
  })
  S.assertEqual(active[2].text, "Product: minecraft:gunpowder ×2", "active product stays")

  locale:set("zh")
  local zhTerm = S.newFakeTerm(100, 16)
  local zhView = S.newFakeView()
  local zhScreen = Screen.new({
    locale = locale,
    text = text,
    view = zhView,
    term = zhTerm,
  })
  zhScreen:draw({
    phase = C.PHASE_READY,
    product = r006.output,
  })
  local zhLines = zhView.lines
  S.assertEqual(zhLines[1].text, "状态：样品已就绪，等待炼金台", "zh status")
  S.assertEqual(zhLines[2].text, "产物：minecraft:clay ×4", "zh product label")
  locale:set("en")
end
