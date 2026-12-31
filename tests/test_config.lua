-- Configuration tests
local Locale = require("alchemy_locale")
local Config = require("alchemy_config")

return function(S)
  local locale = Locale.new()
  local fs = S.newFakeFS()
  local config = Config.new({
    locale = locale,
    filesystem = fs,
    path = "/home/alchemy.cfg",
  })

  S.assertEqual(config:fileName(), "alchemy.cfg", "config file name")
  S.assertEqual(config:exists(), false, "config initially absent")
  local defaults = config:defaultConfig()
  S.assertEqual(defaults.language, "en", "default language")
  S.assertEqual(defaults.pollTicks, 10, "default poll ticks")

  local cfg = {
    language = "zh",
    transposerAddress = "transposer0",
    altarSide = 3,
    sampleSide = 2,
    pollTicks = 12,
  }
  local saved, saveError = config:save(cfg)
  S.assertTrue(saved, tostring(saveError))
  S.assertEqual(config:exists(), true, "config saved")
  local content = fs.files["/home/alchemy.cfg"]
  S.assertContains(content, "version=1", "saved version")
  S.assertContains(content, "language=zh", "saved language")
  S.assertContains(content, "transposerAddress=transposer0", "saved address")
  S.assertContains(content, "altarSide=3", "saved altar side")
  S.assertContains(content, "sampleSide=2", "saved sample side")
  S.assertContains(content, "pollTicks=12", "saved poll ticks")

  local loaded, loadError = config:load()
  S.assertTrue(loaded ~= nil, tostring(loadError))
  S.assertEqual(loaded.language, "zh", "loaded language")
  S.assertEqual(loaded.transposerAddress, "transposer0", "loaded address")
  S.assertEqual(loaded.altarSide, 3, "loaded altar side")
  S.assertEqual(loaded.sampleSide, 2, "loaded sample side")
  S.assertEqual(loaded.pollTicks, 12, "loaded poll ticks")

  fs.files["/home/alchemy.cfg"] = table.concat({
    "# comment",
    "version=1",
    "language = en",
    "",
    "transposerAddress=abc",
    "altarSide=2",
    "sampleSide=3",
    "pollTicks=20",
    "futureKey=ignored",
  }, "\n")
  loaded, loadError = config:load()
  S.assertTrue(loaded ~= nil, tostring(loadError))
  S.assertEqual(loaded.language, "en", "comment language")
  S.assertEqual(loaded.pollTicks, 20, "max poll ticks accepted")
  S.assertEqual(loaded.altarSide, 2, "altar side after comment")

  fs.files["/home/alchemy.cfg"] = table.concat({
    "version=1",
    "language=en",
    "pollTicks=10",
  }, "\n")
  loaded, loadError = config:load()
  S.assertTrue(loaded ~= nil, tostring(loadError))
  S.assertEqual(loaded.transposerAddress, nil, "optional address missing")
  S.assertEqual(loaded.altarSide, nil, "optional altar side missing")

  fs.files["/home/alchemy.cfg"] = "version=2\n"
  local _, versionError = config:load()
  S.assertContains(tostring(versionError), "configuration version", "version rejected")

  fs.files["/home/alchemy.cfg"] = "version=1\nnot a setting\n"
  local _, formatError = config:load()
  S.assertContains(tostring(formatError), "Line 2", "malformed line rejected")

  fs.files["/home/alchemy.cfg"] = "version=1\npollTicks=21\n"
  local _, pollError = config:load()
  S.assertContains(tostring(pollError), "pollTicks", "poll range rejected")

  fs.files["/home/alchemy.cfg"] = "version=1\nlanguage=fr\n"
  local _, languageError = config:load()
  S.assertContains(tostring(languageError), "language", "language rejected")

  fs.files["/home/alchemy.cfg"] = "version=1\naltarSide=hello\n"
  local _, integerError = config:load()
  S.assertContains(tostring(integerError), "altarSide", "integer rejected")

  fs.files = {}
  local missing, missingError = config:load()
  S.assertEqual(missing, nil, "missing config")
  S.assertTrue(type(missingError) == "string", "missing config error")

  local incomplete = config:defaultConfig()
  local incompleteSaved, incompleteError = config:save(incomplete)
  S.assertEqual(incompleteSaved, false, "incomplete config not saved")
  S.assertTrue(type(incompleteError) == "string", "incomplete config error")

  local sameSides = {
    language = "en",
    transposerAddress = "abc",
    altarSide = 2,
    sampleSide = 2,
    pollTicks = 10,
  }
  local _, sameError = config:save(sameSides)
  S.assertContains(tostring(sameError), "different", "same sides rejected")

  locale:set("zh")
  local _, zhError = config:save(sameSides)
  S.assertContains(tostring(zhError), "不能相同", "localized config error")
end
