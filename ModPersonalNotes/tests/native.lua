local Store = dofile("Contents/mods/ModPersonalNotes/42/media/lua/shared/ModPersonalNotes/Store.lua")
assert(Store.save(CN_ID, CN_NOTE))
local first = Store.read(Store.path(CN_ID))
assert(first and not first:find("[^%z\1-\127]"))
Store.cache = {}
assert(Store.get(CN_ID) == CN_NOTE)
assert(Store.save(CN_ID, CN_NOTE .. "second"))
assert(Store.unpack(CN_ID, Store.read(Store.path(CN_ID) .. ".bak.txt")) == CN_NOTE)
assert(Store.save(CN_ID, ""))
Store.cache = {}
assert(Store.get(CN_ID) == "")
assert(Store.save(CN_ID, CN_NOTE))
assert(Store.save(CN_ID, "latest"))
Store.write(Store.path(CN_ID), "interrupted")
Store.cache = {}
local recovered, err = Store.get(CN_ID)
assert(recovered == CN_NOTE and err)
assert(Store.save(CN_ID, CN_NOTE .. "recovered"))
Store.cache = {}
assert(Store.get(CN_ID) == CN_NOTE .. "recovered")
assert(Store.save("EmptyFirstNote", ""))
Store.cache = {}
assert(Store.get("EmptyFirstNote") == "")
