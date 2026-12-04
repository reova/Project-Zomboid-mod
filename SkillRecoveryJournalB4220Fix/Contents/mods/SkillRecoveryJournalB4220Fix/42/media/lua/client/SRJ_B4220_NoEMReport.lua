-- Skill Recovery Journal B42.20 Fix: hide the informational report entry that
-- the original SRJ mod registers in Error Magnifier. The entry only shows
-- sandbox/mod/character debug data and is easily mistaken for an error.
-- Unregistering it does not change any SRJ behavior or data.

local ok, errorMagnifier = pcall(require, "errorMagnifier_Main")
if ok and errorMagnifier and errorMagnifier.unregisterDebugReport then
    errorMagnifier.unregisterDebugReport("SkillRecoveryJournal")
    print("SRJ B42.20 Fix: removed Error Magnifier report entry for SkillRecoveryJournal")
end
