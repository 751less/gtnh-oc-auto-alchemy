-- End-to-end tests
local C = require("alchemy_constants")
local RecipeBook = require("alchemy_recipes")

return function(S)
  local root = rawget(_G, "ALCHEMY_ROOT") or os.getenv("ALCHEMY_ROOT")
  root = root:gsub("\\", "/")
  local book = assert(RecipeBook.new(require("recipes")))
  local r006 = book:getById("r006")
  local world = S.newWorld()
  S.fillInput(world, r006)
  S.addSample(world, r006, 4)

  local fs = S.newFakeFS()
  local term = S.newFakeTerm(50, 16)
  local events = {
    S.key("\r", C.KEY_ENTER),
    S.key("", C.KEY_DOWN),
    S.key("", C.KEY_DOWN),
    S.key("", C.KEY_DOWN),
    S.key("", C.KEY_DOWN),
    S.key("", C.KEY_DOWN),
    S.key("\r", C.KEY_ENTER),
    { "interrupted" },
  }
  local event = S.newFakeEvent(events)

  package.loaded["term"] = term
  package.loaded["event"] = event
  package.loaded["component"] = world.component
  package.loaded["filesystem"] = fs

  for name in pairs(package.loaded) do
    if name:match("^alchemy_") or name == "recipes" then
      package.loaded[name] = nil
    end
  end
  package.path = "./?.lua"

  local chunk, loadError = loadfile(root .. "/alchemy.lua")
  S.assertTrue(chunk ~= nil, "entrypoint load: " .. tostring(loadError))
  local ok, runtimeError = pcall(chunk)
  S.assertTrue(ok, "entrypoint run: " .. tostring(runtimeError))

  S.assertEqual(world.altarSlots[1].name, "minecraft:clay", "e2e placed sample")
  S.assertEqual(world.altarSlots[1].size, 1, "e2e sample size")

  local configPath = root .. "/alchemy.cfg"
  S.assertTrue(fs.files[configPath] ~= nil, "e2e saved configuration next to the entrypoint")
  local saved = fs.files[configPath]
  S.assertContains(saved, "language=en", "e2e saved language")
  S.assertContains(saved, "transposerAddress=transposer0", "e2e saved transposer")
  S.assertContains(saved, "altarSide=3", "e2e saved altar")
  S.assertContains(saved, "sampleSide=2", "e2e saved sample")
  S.assertContains(saved, "pollTicks=10", "e2e saved poll")

  local exitOutput = table.concat(term.writes, "")
  S.assertContains(exitOutput, "stopped", "e2e exit message")
  S.assertEqual(#event.queue, 0, "e2e consumed all scripted events")

  do
    local badTerm = S.newFakeTerm(50, 16)
    local badEvent = S.newFakeEvent({ { "interrupted" } })
    local badFs = S.newFakeFS()
    package.loaded["term"] = badTerm
    package.loaded["event"] = badEvent
    package.loaded["filesystem"] = badFs
    package.loaded["recipes"] = {
      recipes = { { id = "broken" } },
    }
    local secondChunk, secondLoadError = loadfile(root .. "/alchemy.lua")
    S.assertTrue(secondChunk ~= nil, "entrypoint reload: " .. tostring(secondLoadError))
    local secondOk, secondError = pcall(secondChunk)
    S.assertTrue(secondOk, "entrypoint error path: " .. tostring(secondError))
    local errorOutput = table.concat(badTerm.writes, "")
    S.assertContains(errorOutput, "Recipe data error", "e2e recipe error english")
    S.assertContains(errorOutput, "配方数据错误", "e2e recipe error chinese")
    S.assertContains(errorOutput, "output must be a table", "e2e recipe error detail")
    S.assertEqual(#badEvent.queue, 1, "fatal recipe error does not enter setup")
  end
end
