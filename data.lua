-- Machine upgrade technologies and their prototype variants.
--
-- drew-rebalance is an optional dependency: if present it loads first, then
-- this mod overwrites the base machine stats it uses so its upgrade paths
-- always start from the same values.

-- foundry
pcall(function()
    data["raw"]["assembling-machine"]["foundry"]["effect_receiver"]["base_effect"]["productivity"] = 0.1
end)

-- em plant
pcall(function()
    data["raw"]["assembling-machine"]["electromagnetic-plant"]["effect_receiver"]["base_effect"]["productivity"] = 0.1
end)

-- Biolab drain upgrade variants. The base drain is set here to override
-- drew-rebalance; each research level removes 10 percentage points for levels
-- 1-4 and 5 for level 5.
local biolab_base_drain = 90
pcall(function()
    data["raw"]["lab"]["biolab"]["science_pack_drain_rate_percent"] = biolab_base_drain
end)
local biolab_drain_reductions = { 10, 10, 10, 10, 5 }
local biolab_drain_by_level = {}
local biolab_drain = biolab_base_drain
for level, reduction in ipairs(biolab_drain_reductions) do
    biolab_drain = math.max(0, biolab_drain - reduction)
    biolab_drain_by_level[level] = biolab_drain
    local lab = util.table.deepcopy(data.raw["lab"]["biolab"])
    lab.name = "biolab-drain-" .. level
    lab.localised_name = { "entity-name.biolab" }
    lab.hidden_in_factoriopedia = true
    lab.science_pack_drain_rate_percent = biolab_drain
    data:extend({ lab })
end

-- Factoriopedia shows prototype values only, so note the upgrade range here.
pcall(function()
    data.raw["lab"]["biolab"]["factoriopedia_description"] = {
        "factoriopedia-description.biolab",
        tostring(biolab_base_drain),
        tostring(biolab_drain_by_level[#biolab_drain_by_level]),
    }
end)

-- Big mining drill drain upgrade variants. The base drain is set here to
-- override drew-rebalance; each research level removes 10 percentage points
-- for levels 1-4 and 5 for level 5.
local big_mining_drill_base_drain = 90
pcall(function()
    data["raw"]["mining-drill"]["big-mining-drill"]["resource_drain_rate_percent"] = big_mining_drill_base_drain
end)
local big_mining_drill_drain_reductions = { 10, 10, 10, 10, 5 }
local big_mining_drill_drain_by_level = {}
local big_mining_drill_drain = big_mining_drill_base_drain
for level, reduction in ipairs(big_mining_drill_drain_reductions) do
    big_mining_drill_drain = math.max(0, big_mining_drill_drain - reduction)
    big_mining_drill_drain_by_level[level] = big_mining_drill_drain
    local drill = util.table.deepcopy(data.raw["mining-drill"]["big-mining-drill"])
    drill.name = "big-mining-drill-drain-" .. level
    drill.localised_name = { "entity-name.big-mining-drill" }
    drill.hidden_in_factoriopedia = true
    drill.placeable_by = { item = "big-mining-drill", count = 1 }
    drill.resource_drain_rate_percent = big_mining_drill_drain
    data:extend({ drill })
end

-- Factoriopedia shows prototype values only, so note the upgrade range here.
pcall(function()
    data.raw["mining-drill"]["big-mining-drill"]["factoriopedia_description"] = {
        "factoriopedia-description.big-mining-drill",
        tostring(big_mining_drill_base_drain),
        tostring(big_mining_drill_drain_by_level[#big_mining_drill_drain_by_level]),
    }
end)

-- Cryogenic plant module slot upgrades. The base slot count is set here to
-- override drew-rebalance; each research level adds one slot.
local cryogenic_plant_base_slots = 4
pcall(function()
    data.raw["assembling-machine"]["cryogenic-plant"].module_slots = cryogenic_plant_base_slots
end)
local cryogenic_plant_slots_by_level = {}
for level = 1, 5 do
    local slots = cryogenic_plant_base_slots + level
    cryogenic_plant_slots_by_level[level] = slots
    local plant = util.table.deepcopy(data.raw["assembling-machine"]["cryogenic-plant"])
    plant.name = "cryogenic-plant-slots-" .. level
    plant.localised_name = { "entity-name.cryogenic-plant" }
    plant.hidden_in_factoriopedia = true
    plant.placeable_by = { item = "cryogenic-plant", count = 1 }
    plant.module_slots = slots
    data:extend({ plant })
end

local base_science_packs = {
    { "automation-science-pack", 1 },
    { "logistic-science-pack",   1 },
    { "chemical-science-pack",   1 },
    { "production-science-pack", 1 },
    { "utility-science-pack",    1 },
    { "space-science-pack",      1 },
}

-- Research cost per level, shared by all technologies added by the mod.
local level_research_counts = { 2500, 5000, 7500, 10000, 15000 }

local function with_extra_packs(extra_packs)
    local ingredients = {}
    for _, pack in ipairs(base_science_packs) do
        table.insert(ingredients, pack)
    end
    for _, pack in ipairs(extra_packs) do
        table.insert(ingredients, pack)
    end
    return ingredients
end

local foundry_level_science_packs = {
    with_extra_packs({ { "metallurgic-science-pack", 1 } }),
    with_extra_packs({
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
    }),
    with_extra_packs({
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
    }),
    with_extra_packs({
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
    }),
    with_extra_packs({
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
        { "promethium-science-pack",      1 },
    }),
}

local electromagnetic_plant_level_science_packs = {
    with_extra_packs({ { "electromagnetic-science-pack", 1 } }),
    with_extra_packs({
        { "electromagnetic-science-pack", 1 },
        { "metallurgic-science-pack",     1 },
    }),
    with_extra_packs({
        { "electromagnetic-science-pack", 1 },
        { "metallurgic-science-pack",     1 },
        { "agricultural-science-pack",    1 },
    }),
    with_extra_packs({
        { "electromagnetic-science-pack", 1 },
        { "metallurgic-science-pack",     1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
    }),
    with_extra_packs({
        { "electromagnetic-science-pack", 1 },
        { "metallurgic-science-pack",     1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
        { "promethium-science-pack",      1 },
    }),
}

local biolab_science_packs = {
    with_extra_packs({ { "agricultural-science-pack", 1 } }),
    with_extra_packs({
        { "agricultural-science-pack",    1 },
        { "electromagnetic-science-pack", 1 },
    }),
    with_extra_packs({
        { "agricultural-science-pack",    1 },
        { "electromagnetic-science-pack", 1 },
        { "metallurgic-science-pack",     1 },
    }),
    with_extra_packs({
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
        { "promethium-science-pack",      1 },
    }),
    with_extra_packs({
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
        { "promethium-science-pack",      1 },
    }),
}

local cryogenic_science_packs = {
    with_extra_packs({
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
    }),
    with_extra_packs({
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
    }),
    with_extra_packs({
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
        { "promethium-science-pack",      1 },
    }),
    with_extra_packs({
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
        { "promethium-science-pack",      1 },
    }),
    with_extra_packs({
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
        { "promethium-science-pack",      1 },
    }),
}

for level = 1, 5 do
    data:extend({
        {
            type = "technology",
            name = "cryogenic-plant-module-slots-" .. level,
            localised_name = "Cryogenic plant module slots " .. level,
            localised_description = "Adds one module slot to the cryogenic plant.",
            icon = "__space-age__/graphics/technology/cryogenic-plant.png",
            icon_size = 256,
            order = "z9", -- where it sorts in the tech tree
            upgrade = true,
            effects = {
                {
                    type = "nothing", -- display-only; control.lua swaps the entity prototype
                    icons = {
                        { icon = "__space-age__/graphics/technology/cryogenic-plant.png",                        icon_size = 256 },
                        { icon = "__core__/graphics/icons/technology/effect-constant/effect-constant-count.png", icon_size = 64, scale = 0.5, shift = { 0, 0 } },
                    },
                    effect_description = "Cryogenic plant module slots +1.",
                },
            },
            prerequisites = level == 1 and { "cryogenic-plant" } or
                { "cryogenic-plant-module-slots-" .. (level - 1) },
            unit = {
                count = level_research_counts[level],
                time = 30,
                ingredients = cryogenic_science_packs[level],
            },
        }
    })
end

for level = 1, 5 do
    local productivity_bump = level == 5 and 5 or 10
    data:extend({
        {
            type = "technology",
            name = "foundry-productivity-" .. level,
            localised_name = "Foundry productivity " .. level,
            localised_description = "Know your machines. Increases foundry productivity by " .. productivity_bump .. "%.",
            icon = "__space-age__/graphics/technology/foundry.png",
            icon_size = 256,
            order = "z9", -- where it sorts in the tech tree
            upgrade = true,
            effects = {
                {
                    type = "nothing", -- display-only; control.lua applies the real bonus
                    icons = {
                        { icon = "__space-age__/graphics/technology/foundry.png",                                              icon_size = 256 },
                        { icon = "__core__/graphics/icons/technology/effect-constant/effect-constant-mining-productivity.png", icon_size = 64, scale = 0.5, shift = { 0, 0 } },
                    },
                    effect_description = "Foundry productivity +" .. productivity_bump .. "%.",
                },
            },
            prerequisites = level == 1 and { "foundry" } or { "foundry-productivity-" .. (level - 1) },
            unit = {
                count = level_research_counts[level],
                time = 30,
                ingredients = foundry_level_science_packs[level],
            },
        }
    })
end

for level = 1, 5 do
    local productivity_bump = level == 5 and 5 or 10
    data:extend({
        {
            type = "technology",
            name = "electromagnetic-plant-productivity-" .. level,
            localised_name = "Electromagnetic plant productivity " .. level,
            localised_description = "Know your machines. Increases electromagnetic plant productivity by " ..
                productivity_bump .. "%.",
            icon = "__space-age__/graphics/technology/electromagnetic-plant.png",
            icon_size = 256,
            order = "z9", -- where it sorts in the tech tree
            upgrade = true,
            effects = {
                {
                    type = "nothing", -- display-only; control.lua applies the real bonus
                    icons = {
                        { icon = "__space-age__/graphics/technology/electromagnetic-plant.png",                                icon_size = 256 },
                        { icon = "__core__/graphics/icons/technology/effect-constant/effect-constant-mining-productivity.png", icon_size = 64, scale = 0.5, shift = { 0, 0 } },
                    },
                    effect_description = "Electromagnetic plant productivity +" .. productivity_bump .. "%.",
                },
            },
            prerequisites = level == 1 and { "electromagnetic-plant" } or
                { "electromagnetic-plant-productivity-" .. (level - 1) },
            unit = {
                count = level_research_counts[level],
                time = 30,
                ingredients = electromagnetic_plant_level_science_packs[level],
            },
        }
    })
end

for level = 1, 5 do
    local drain_reduction = level == 5 and 5 or 10
    data:extend({
        {
            type = "technology",
            name = "biolab-science-drain-" .. level,
            localised_name = "Biolab science pack efficiency " .. level,
            localised_description = "Reduces biolab science pack drain by " .. drain_reduction .. "%.",
            icon = "__space-age__/graphics/technology/biolab.png",
            icon_size = 256,
            order = "z9", -- where it sorts in the tech tree
            upgrade = true,
            effects = {
                {
                    type = "nothing", -- display-only; control.lua swaps the lab prototype
                    icons = {
                        { icon = "__space-age__/graphics/technology/biolab.png",                                                   icon_size = 256 },
                        { icon = "__core__/graphics/icons/technology/effect-constant/effect-constant-laboratory-productivity.png", icon_size = 64, scale = 0.5, shift = { 0, 0 } },
                    },
                    effect_description = "Biolab science pack drain reduced by " .. drain_reduction .. "%",
                },
            },
            prerequisites = level == 1 and { "biolab" } or { "biolab-science-drain-" .. (level - 1) },
            unit = {
                count = level_research_counts[level],
                time = 30,
                ingredients = biolab_science_packs[level],
            },
        }
    })
end

for level = 1, 5 do
    local drain_reduction = level == 5 and 5 or 10
    data:extend({
        {
            type = "technology",
            name = "big-mining-drill-resource-drain-" .. level,
            localised_name = "Big mining drill resource drain efficiency " .. level,
            localised_description = "Reduces big mining drill resource drain by " .. drain_reduction .. "%.",
            icon = "__space-age__/graphics/technology/big-mining-drill.png",
            icon_size = 256,
            order = "z9", -- where it sorts in the tech tree
            upgrade = true,
            effects = {
                {
                    type = "nothing", -- display-only; control.lua swaps the entity prototype
                    icons = {
                        { icon = "__space-age__/graphics/technology/big-mining-drill.png",                                     icon_size = 256 },
                        { icon = "__core__/graphics/icons/technology/effect-constant/effect-constant-mining-productivity.png", icon_size = 64, scale = 0.5, shift = { 0, 0 } },
                    },
                    effect_description = "Big mining drill resource drain reduced by " .. drain_reduction .. "%",
                },
            },
            prerequisites = level == 1 and { "big-mining-drill" } or
                { "big-mining-drill-resource-drain-" .. (level - 1) },
            unit = {
                count = level_research_counts[level],
                time = 30,
                ingredients = foundry_level_science_packs[level],
            },
        }
    })
end

-- machine bonuses window styles
local gui_styles = data.raw["gui-style"]["default"]
gui_styles["know-your-machines_machine_bonuses_scroll_pane"] = {
    type = "scroll_pane_style",
    extra_padding_when_activated = 0,
}
gui_styles["know-your-machines_machine_bonuses_table"] = {
    type = "table_style",
    horizontal_spacing = 0,
    vertical_spacing = 0,
    vertically_stretchable = "off",
}
