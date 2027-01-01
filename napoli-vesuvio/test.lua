local kit = dofile(os.getenv("ROOT") .. "/tools/testkit.lua")
local fake, check = kit.fake, kit.check
local UNA, DUE, MADRE, CAT, ALTRA = 0x11223344, 0x55667788, 0xea96a76d, 0xb7174333, 0xb82d0dba
local OGG, INDICE, ELENCO, STATI = 0xe87c1c8, 0x900000160, 0x910000000, 0x930000000
local function scheda(id, madre, n, cat) return string.pack("<I4I4I4I4I8I4", id, madre, n, n, n > 0 and STATI or 0, cat) .. ("\0"):rep(0x58 - 28) end

-- caso.tabella = false: la tabella dei nomi non contiene i nomi. caso.cat: la categoria scritta nelle schede.
local function memoria(caso)
  local c, nomi, cat = {}, {}, caso.cat or CAT
  for i = 1, 22000 do c[i] = scheda(0x10000000 + i, 7, 0, ALTRA) nomi[i] = string.pack("<I4I4I4", 0x10000000 + i, i - 1, 1) end
  local function metti(i, id, ...) c[i] = scheda(id, ...) if caso.tabella ~= false then nomi[i] = string.pack("<I4I4I4", id, i - 1, 1) end end
  if not caso.vuota then
    metti(21000, UNA, MADRE, 0, cat) metti(4500, DUE, 0, 0, cat) metti(200, MADRE, 0, 2, cat)
  end
  local mem = {{OGG, string.pack("<I8I4I4I8I4I4I8", 0, 35000, 22000, INDICE, 32768, 22000, ELENCO) .. ("\0"):rep(0x100)},
               {INDICE, table.concat(c) .. ("\0"):rep(8192)}, {ELENCO, ("\128"):rep(16) .. table.concat(nomi) .. ("\0"):rep(8192)},
               {STATI, string.pack("<I4", 0x668eb5c3) .. ("\1"):rep(0x1000)}}
  return function(_, a)
    for _, m in ipairs(mem) do if a >= m[1] and a < m[1] + #m[2] then return m[2]:sub(a - m[1] + 1, a - m[1] + 4096) end end
  end
end
local function rapporto() return fake.files["rapporto.txt"] or "" end
local function addosso(...)
  local l = {{item = 99, category = ALTRA}}
  for _, id in ipairs({...}) do l[#l + 1] = {item = id, category = CAT} end
  fake.worn[fake.player] = l
end
local function gira(leggi, ...)
  fake.reset() fake.load(kit.mod) addosso(...)
  fake.memory = setmetatable({}, {__index = leggi})
  fake.frame(2500)
  return rapporto()
end
for _, caso in ipairs({{"con la tabella dei nomi", true}, {"senza", false}}) do
  local t = gira(memoria({tabella = caso[2]}), UNA)
  check(caso[1] .. ": trova la maglia indossata", t:find("SCHEDA 11223344 in %x+: 44332211") ~= nil)
  check(caso[1] .. ": risale alla madre e ne legge gli stati", t:find("SCHEDA ea96a76d in") ~= nil and t:find("STATO 1") ~= nil)
  check(caso[1] .. ": nessun errore", not t:find("ERRORE") and not t:find("00000063"))
end
-- si cambia maglia mentre la sonda gira
local t = gira(memoria({}), UNA)
check("la seconda non c'e' ancora", not t:find("MAGLIA 2"))
addosso(DUE) fake.frame(2500) t = rapporto()
check("cambiando maglia legge anche la nuova, una volta sola", t:find("MAGLIA 2: 55667788 tshirts") and t:find("SCHEDA 55667788") and not t:find("MAGLIA 3"))
t = gira(memoria({}))
check("senza maglia aspetta ed elenca il resto", t:find("INDOSSATO 00000063 categoria b82d0dba") and not t:find("MAGLIA"))
addosso(UNA) fake.frame(2500) check("e la legge appena la metti", rapporto():find("SCHEDA 11223344") ~= nil)
t = gira(memoria({vuota = true}), UNA)
check("se la scheda non c'e' lo dice", not t:find("SCHEDA") and t:find("non trovata") and not t:find("ERRORE"))
for _, k in ipairs({{"shirts", 0x1b3e549c}, {"altshirts", 0xd0c4e8d3}}) do
  CAT = k[2] t = gira(memoria({}), UNA)
  check("legge anche la categoria " .. k[1], t:find("MAGLIA 1: 11223344 " .. k[1]) and t:find("SCHEDA 11223344"))
end
CAT = 0xb7174333
t = gira(memoria({cat = 1}), UNA)
check("categoria sbagliata: non la conta", not t:find("SCHEDA"))
t = gira(function() error("lettura rifiutata") end, UNA)
check("letture rifiutate: nessun errore", t:find("OGGETTO non leggibile") ~= nil and not t:find("ERRORE"))
local f = assert(io.open(kit.mod .. "/main.lua")):read("a")
check("non scrive e non cambia i vestiti", not f:find("mem_write") and not f:find("worn_equip") and not f:find("worn_remove"))
kit.done()
