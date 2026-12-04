local panel = ModPersonalNotesTestPanel
local originalNote = panel.mpnEntry:getInternalText()
panel.mpnStatusKey = "Saved"
selectLanguage("CN")
panel:render()
assert(panel.mpnEdit.title == CN_EDIT, "CN edit: " .. panel.mpnEdit.title)
assert(panel.mpnToggle.title == CN_ORIGINAL, "CN toggle: " .. panel.mpnToggle.title)
assert(panel.mpnStatus == CN_SAVED, "CN status: " .. panel.mpnStatus)
selectLanguage("EN")
panel:render()
assert(panel.mpnEdit.title == "Edit notes", "EN edit: " .. panel.mpnEdit.title)
assert(panel.mpnToggle.title == "Mod info", "EN toggle: " .. panel.mpnToggle.title)
assert(panel.mpnSave.title == "Save" and panel.mpnCancel.title == "Cancel")
assert(panel.mpnStatus == "Saved")
assert(panel.mpnEntry.placeholder == "No personal note. Click Edit notes to write one.")
for _, button in ipairs(panel.mpnButtons) do
    assert(button.x + button.width <= panel.width - 211, "EN button bounds")
end
-- Languages without their own translation use the English resource.
selectLanguage("FR")
panel:render()
assert(panel.mpnEdit.title == "Edit notes")
selectLanguage("CN")
panel:render()
assert(panel.mpnEdit.title == CN_EDIT and panel.mpnStatus == CN_SAVED)
assert(panel.mpnEntry:getInternalText() == originalNote)
print("PASS language: native CN/EN loading, English fallback, live labels, status, placeholder, unchanged notes")
