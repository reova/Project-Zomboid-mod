VCDOnFoot = {}
function VCDOnFoot.reset(player)
    if player:getVehicle() or player:isDead() then return false end
    player:setBlockMovement(false)
    player:setIgnoreMovement(false)
    for _,key in ipairs({'bEnteringVehicle','bExitingVehicle','EnterAnimationFinished','ExitAnimationFinished','bSwitchingSeat','SwitchSeatAnimationFinished'}) do
        player:clearVariable(key)
    end
    player:checkActionGroup()
    -- Use character-level Lua APIs; ActionContext/AdvancedAnimator are not exposed.
    -- PlayAnim("Idle") is also a no-op in this build.
    player:spinToZeroAllAnimNodes()
    return true
end
