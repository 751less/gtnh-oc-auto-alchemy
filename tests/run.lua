-- Test runner
local root = assert(
  rawget(_G, "ALCHEMY_ROOT") or os.getenv("ALCHEMY_ROOT"),
  "ALCHEMY_ROOT is not set"
)
root = root:gsub("\\", "/")
package.path = table.concat({
  root .. "/src/lib/?.lua",
  root .. "/src/?.lua",
  root .. "/tests/?.lua",
}, ";") .. ";" .. package.path

local Support = require("support")

local suites = {
  "test_keys",
  "test_recipes",
  "test_config",
  "test_inventory",
  "test_hardware",
  "test_controller",
  "test_screen",
  "test_setup",
  "test_runtime",
  "test_diagnose",
  "test_e2e",
}

for _, name in ipairs(suites) do
  local test = require(name)
  test(Support)
  print("PASS " .. name)
end

print(string.format("All %d test suites passed", #suites))
