-- Keyboard tests
local Keys = require("alchemy_keys")
local C = require("alchemy_constants")

return function(S)
  S.assertTrue(Keys.isControlC(3), "numeric Ctrl+C")
  S.assertTrue(Keys.isControlC("\3"), "string Ctrl+C")
  S.assertTrue(not Keys.isControlC("c"), "plain c is not Ctrl+C")

  S.assertTrue(Keys.matchesLetter("c", "c"), "lowercase letter")
  S.assertTrue(Keys.matchesLetter("C", "c"), "uppercase letter")
  S.assertTrue(Keys.matchesLetter(99, "c"), "byte letter")
  S.assertTrue(not Keys.matchesLetter("r", "c"), "different letter")

  S.assertEqual(
    Keys.menuAction(0, C.KEY_UP),
    "up",
    "up arrow"
  )
  S.assertEqual(
    Keys.menuAction("s", 0),
    "down",
    "s moves down"
  )
  S.assertEqual(
    Keys.menuAction("\r", 0),
    "enter",
    "carriage return confirms"
  )
  S.assertEqual(
    Keys.menuAction("q", 0),
    "escape",
    "q cancels"
  )
  S.assertEqual(
    Keys.menuAction(0, C.KEY_BACK),
    "escape",
    "backspace cancels"
  )
  S.assertEqual(
    Keys.menuAction("x", 0),
    nil,
    "unknown key"
  )
end
