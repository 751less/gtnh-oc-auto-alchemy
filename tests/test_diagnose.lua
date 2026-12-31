-- Diagnose tests
return function(S)
  local root = rawget(_G, "ALCHEMY_ROOT") or os.getenv("ALCHEMY_ROOT")
  root = root:gsub("\\", "/")

  local moduleNames = { "component", "term", "event", "filesystem", "shell" }
  local savedModules = {}
  for _, name in ipairs(moduleNames) do
    savedModules[name] = package.loaded[name]
  end

  local function runDiagnose(world, fs, logArgument)
    local term = S.newFakeTerm(50, 16)
    local events = {}
    for index = 1, 20 do
      events[index] = S.key("", 0)
    end
    local event = S.newFakeEvent(events)
    package.loaded["component"] = world.component
    package.loaded["term"] = term
    package.loaded["event"] = event
    package.loaded["filesystem"] = fs
    package.loaded["shell"] = nil
    local chunk, loadError = loadfile(root .. "/diagnose.lua")
    S.assertTrue(chunk ~= nil, "diagnose load: " .. tostring(loadError))
    local ok, runError = pcall(chunk, logArgument)
    S.assertTrue(ok, "diagnose run: " .. tostring(runError))
    return table.concat(term.writes, ""), event
  end

  do
    local world = S.newWorld()
    local fs = S.newFakeFS()
    local output = runDiagnose(world, fs, nil)
    local logPath = root .. "/diagnose.log"
    S.assertTrue(fs.files[logPath] ~= nil, "diagnose default log exists")
    local log = fs.files[logPath]
    S.assertContains(log, "Ballad of Alchemy diagnostics", "log title")
    S.assertContains(log, "Generated / 生成时间:", "log timestamp")
    S.assertContains(log, "tile.bloodAltar", "log altar name")
    S.assertContains(log, "tile.chest", "log sample name")
    S.assertContains(log, "container.chest", "log input name")
    S.assertContains(log, "aw.TEWritingTable", "log table name")
    S.assertContains(log, "Log target / 日志目标: " .. logPath, "log target line")
    S.assertContains(log, "no inventory", "log empty sides")
    S.assertContains(
      log,
      "Transposer-side roles / 转运器侧库存角色: altars=1, tables=0, other inventories=1",
      "log transposer role counts"
    )
    S.assertContains(output, "Log written / 日志已写入: " .. logPath, "screen log status")
    S.assertContains(output, "Press any key to exit", "diagnose paged screen")
  end

  do
    local world = S.newWorld()
    local fs = S.newFakeFS()
    local output = runDiagnose(world, fs, "/home/custom-diag.log")
    local logPath = "/home/custom-diag.log"
    S.assertTrue(fs.files[logPath] ~= nil, "diagnose custom log exists")
    S.assertContains(fs.files[logPath], "tile.bloodAltar", "custom log contents")
    S.assertContains(output, "Log written / 日志已写入: " .. logPath, "custom log status")
  end

  do
    local world = S.newWorld()
    local fs = S.newFakeFS()
    fs.open = function()
      return nil, "disk full"
    end
    local output = runDiagnose(world, fs, "/home/full.log")
    S.assertContains(output, "Log write failed / 日志写入失败: disk full", "log failure shown")
    S.assertContains(output, "tile.bloodAltar", "diagnostic still visible on write failure")
  end

  do
    local world = S.newWorld()
    world.inventoryAddresses = {}
    local fs = S.newFakeFS()
    runDiagnose(world, fs, nil)
    local log = fs.files[root .. "/diagnose.log"]
    S.assertContains(
      log,
      "Note / 提示: no Adapter inventory components",
      "adapter inventory note"
    )
    S.assertContains(log, "enableInventoryDriver=false", "inventory driver note")
    S.assertContains(log, "Alchemy Table: a Transposer side", "role expectation")
  end

  for _, name in ipairs(moduleNames) do
    package.loaded[name] = savedModules[name]
  end
end
