VCDNotice={}
local recent=setmetatable({}, {__mode='k'})
function VCDNotice.show(player,text)
    if not player or player:isDead() or type(text)~='string' or text=='' then return false end
    local now=getTimestampMs()
    local previous=recent[player]
    if previous and previous.text==text and now-previous.time<1500 then return false end
    -- Add only the overhead text; bypass speech and world-sound handling.
    player:addLineChatElement(text)
    recent[player]={text=text,time=now}
    return true
end
