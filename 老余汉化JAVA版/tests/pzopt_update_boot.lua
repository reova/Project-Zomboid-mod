Keyboard={KEY_F9=67}
keyBinding={{value="Move forward",key=17},{value="Display FPS",key=66},{value="Keep original",key=44}}
DEFAULT_TEXTS={}
getPerformance=function()
    return {
        hasPzoptOptions=function()return ACTIVE end,
        pzoptDefaultUiText=function(_,key,value)DEFAULT_TEXTS[key]=value end,
    }
end
