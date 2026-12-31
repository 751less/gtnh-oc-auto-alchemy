-- Recipe tests
local RecipeBook = require("alchemy_recipes")
local C = require("alchemy_constants")

return function(S)
  local data = require("recipes")
  local book, loadError = RecipeBook.new(data)
  S.assertTrue(book ~= nil, tostring(loadError))
  S.assertEqual(book:count(), 60, "effective recipe count")
  S.assertEqual(book:getById("r006").output.item, "minecraft:clay")
  S.assertEqual(book:getById("r060").output.item, "etfuturum:shulker_shell")

  local function stacksFromRecipe(recipe)
    local stacks = {}
    for index, ingredient in ipairs(recipe.inputs) do
      stacks[index] = S.inputStack(ingredient)
    end
    return stacks
  end

  for _, recipe in ipairs(book.recipes) do
    local target, candidates, hasItems = book:matchInput(
      stacksFromRecipe(recipe)
    )
    S.assertEqual(#candidates, 1, recipe.id .. " candidate count")
    S.assertEqual(target.id, recipe.id, recipe.id .. " target")
    S.assertTrue(hasItems, recipe.id .. " has items")
  end

  for _, recipe in ipairs(book.recipes) do
    local output = S.outputStack(recipe, 1)
    output.nbt = "{material:\"whatever\"}"
    S.assertEqual(book:byOutput(output).id, recipe.id, recipe.id .. " by output")
  end

  local r006 = book:getById("r006")
  local r007 = book:getById("r007")
  local r016 = book:getById("r016")
  local r018 = book:getById("r018")
  local r054 = book:getById("r054")

  for damage = 0, 15 do
    local stacks = stacksFromRecipe(r006)
    for _, stack in ipairs(stacks) do
      if stack.name == "minecraft:hardened_clay" then
        stack.damage = damage
      end
    end
    local target, candidates = book:matchInput(stacks)
    S.assertEqual(#candidates, 1, "clay wildcard " .. damage)
    S.assertEqual(target.id, "r006", "clay wildcard target " .. damage)
  end
  for damage = 0, 15 do
    local stacks = stacksFromRecipe(r007)
    stacks[1].damage = damage
    local target, candidates = book:matchInput(stacks)
    S.assertEqual(#candidates, 1, "wool wildcard " .. damage)
    S.assertEqual(target.id, "r007", "wool wildcard target " .. damage)
  end
  local glassTarget = book:matchInput(stacksFromRecipe(r016))
  S.assertEqual(glassTarget.id, "r016", "glass wildcard target")

  local extra = stacksFromRecipe(r006)
  extra[5] = S.stack("minecraft:water_bucket", 0, 2)
  extra[6] = S.stack("minecraft:hardened_clay", 14, 3)
  local target, candidates = book:matchInput(extra)
  S.assertEqual(#candidates, 1, "extra allowed quantities")
  S.assertEqual(target.id, "r006", "extra allowed target")

  local coal = book:matchInput({ S.stack("minecraft:coal", 1, 6) })
  S.assertEqual(coal.id, "r018", "one stack of six charcoal")

  local stackedCloth = book:matchInput({
    S.stack("minecraft:hardened_clay", 2, 4),
    S.stack("minecraft:water_bucket", 0, 1),
  })
  S.assertEqual(stackedCloth.id, "r006", "stacked wildcard ingredient")

  local partial = stacksFromRecipe(r006)
  table.remove(partial, 1)
  local targetPartial, candidatesPartial, hasItemsPartial =
    book:matchInput(partial)
  S.assertEqual(targetPartial, nil, "partial target")
  S.assertEqual(#candidatesPartial, 0, "partial candidate count")
  S.assertTrue(hasItemsPartial, "partial still has items")

  local mixed = stacksFromRecipe(r006)
  mixed[#mixed + 1] = S.stack("minecraft:flint", 0, 1)
  local _, mixedCandidates = book:matchInput(mixed)
  S.assertEqual(#mixedCandidates, 0, "mixed recipe candidate count")

  local emptyTarget, emptyCandidates, emptyHasItems = book:matchInput({})
  S.assertEqual(emptyTarget, nil, "empty target")
  S.assertEqual(#emptyCandidates, 0, "empty candidate count")
  S.assertTrue(not emptyHasItems, "empty has no items")

  local _, wrongDamageCandidates = book:matchInput({
    S.stack("minecraft:coal", 0, 5),
  })
  S.assertEqual(#wrongDamageCandidates, 0, "wrong damage does not match")

  local tgreg = stacksFromRecipe(r054)
  for _, stack in ipairs(tgreg) do
    if stack.name == "TGregworks:tGregToolPartArrowHead" then
      stack.nbt = "{material:\"NotTitanium\"}"
    end
  end
  local tgregTarget, tgregCandidates = book:matchInput(tgreg)
  S.assertEqual(#tgregCandidates, 1, "NBT ignored candidate count")
  S.assertEqual(tgregTarget.id, "r054", "NBT ignored target")

  local samples = {
    [2] = S.outputStack(r006, 4),
    [7] = S.outputStack(r018, 5),
  }
  S.assertEqual(book:findSampleSlot(samples, 9, r006), 2, "sample slot clay")
  S.assertEqual(book:findSampleSlot(samples, 9, r018), 7, "sample slot coal")
  S.assertEqual(book:findSampleSlot(samples, 9, r054), nil, "missing sample")
  samples[2].nbt = "{anything:1}"
  S.assertEqual(book:matchesOutput(r006, samples[2]), true, "NBT ignored for sample")

  local minimalOutput = { item = "minecraft:stone", damage = 0, count = 1 }
  local minimalInput = {
    item = "minecraft:stone",
    damage = 0,
    count = 1,
    wildcard = false,
  }
  local function minimal(id, output, input)
    return {
      id = id,
      output = output or minimalOutput,
      inputs = { input or minimalInput },
      bloodOrbLevel = 1,
      amountNeeded = 1,
    }
  end
  local _, duplicateError = RecipeBook.new({
    recipes = {
      minimal("a", minimalOutput),
      minimal("b", minimalOutput),
    },
  })
  S.assertContains(tostring(duplicateError), "duplicate recipe output", "duplicate output rejected")
  local _, duplicateIdError = RecipeBook.new({
    recipes = {
      minimal("same"),
      minimal("same", { item = "minecraft:dirt", damage = 0, count = 1 }),
    },
  })
  S.assertContains(tostring(duplicateIdError), "duplicate recipe id", "duplicate id rejected")
  local _, badWildcardError = RecipeBook.new({
    recipes = {
      minimal("bad", minimalOutput, {
        item = "minecraft:stone",
        damage = 0,
        count = 1,
        wildcard = true,
      }),
    },
  })
  S.assertContains(tostring(badWildcardError), "wildcard", "bad wildcard rejected")
  local _, countError = RecipeBook.new({
    recipeCount = 2,
    recipes = { minimal("one") },
  })
  S.assertContains(tostring(countError), "recipeCount", "recipe count mismatch rejected")
end
