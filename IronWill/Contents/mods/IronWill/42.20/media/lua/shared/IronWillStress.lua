local function ironWillPreventStress(player)
    if not player or player:isDead() then
        return
    end

    local trait = IronWillRegistries and IronWillRegistries.ironwill
    if not trait or not player:hasTrait(trait) then
        return
    end

    local stats = player:getStats()
    if stats then
        stats:set(CharacterStat.STRESS, 0)
    end
end

Events.OnPlayerUpdate.Add(ironWillPreventStress)
