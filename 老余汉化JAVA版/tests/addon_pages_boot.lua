-- Stand-ins for what the four upstream files expect from the game and from their Java parts.
getActivatedMods=function()return {contains=function()return false end}end
RollingHills={isEnabled=function()return true end,isModernViewpoint=function()return true end,getTerrainSource=function()return 0 end,
    getAmplitude=function()return 24 end,getWavelength=function()return 1 end,setEnabled=function()end,setTerrainSource=function()end,
    configure=function()end,startWorld=function()end}
getFileReader=function()return nil end
getFileWriter=function()return nil end
getTimestampMs=function()return 0 end
INMController={}
