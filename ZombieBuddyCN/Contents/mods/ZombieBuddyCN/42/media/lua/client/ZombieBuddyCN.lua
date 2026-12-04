-- ZombieBuddyCN: ZombieBuddy 简体中文汉化辅助脚本（B41/B42 通用）。
-- 仅输出状态日志；翻译本身由 Translate/CN 与签名预加载补丁提供。
local shown = false

local function logStatus()
    if shown then
        return
    end
    shown = true

    local early = false
    local version = "unknown"
    local ok, e, v = pcall(function()
        if not ZombieBuddyCN then
            return false, "unknown"
        end
        local e = ZombieBuddyCN.isEarlyLocalizationActive and ZombieBuddyCN.isEarlyLocalizationActive() or false
        local v = ZombieBuddyCN.getVersion and tostring(ZombieBuddyCN.getVersion()) or "unknown"
        return e, v
    end)
    if ok and type(e) == "boolean" then
        early = e
    end
    if ok and type(v) == "string" then
        version = v
    end

    print("[ZombieBuddyCN] Java v" .. version .. " loaded; early localization active=" .. tostring(early))
    if not early then
        print("[ZombieBuddyCN] 提示：首次启动请在英文审批窗口允许（Allow）本模组，"
            .. "重启后审批界面与水印即为中文。")
    end
end

Events.OnMainMenuEnter.Add(logStatus)
