local kit = dofile(os.getenv("ROOT") .. "/tools/testkit.lua")
local fake, check = kit.fake, kit.check
fake.load(kit.mod)
fake.frame(2) check("a piedi", kit.texts()[1] == "Modello: a piedi", kit.texts()[1])
local car = fake.vehicle(5, {x = 0.0, y = 0.0, z = 0.0})
fake.natives["PED::GET_VEHICLE_PED_IS_USING"] = function() return car end
fake.natives["ENTITY::GET_ENTITY_SPEED"] = function() return 10.0 end
fake.frame(2) check("in auto", kit.texts()[1] == "Modello: 36 km/h", kit.texts()[1])
fake.press("F9") fake.frame(2) check("F9 spegne", #kit.texts() == 0)
fake.press("F9") fake.natives["ENTITY::GET_ENTITY_SPEED"] = function() error("prova") end
fake.frame(3) check("un errore si vede", (kit.texts()[1] or ""):find("ERRORE") ~= nil, kit.texts()[1])
kit.done()
