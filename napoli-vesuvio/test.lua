local kit = dofile(os.getenv("ROOT") .. "/tools/testkit.lua")
local fake, check = kit.fake, kit.check
local GIACCA, PANT, MADRE, MADRE_P = 0xc7192c60, 0xf2038834, 0xea96a76d, 0x555a7174
local OGG, INDICE, ELENCO, BLOCCHI, STATI = 0xe87c1c8, 0x900000000, 0x910000000, 0x920000000, 0x930000000
local function scheda(id, madre, n) return string.pack("<I4I4I4I4I8", id, madre, 0, n, n > 0 and STATI or 0) .. ("\0"):rep(0x58 - 24) end

-- caso.blocchi: l'elenco e' una fila di puntatori; altrimenti contiene le schede. caso.madre: false = schede con la madre sbagliata.
local function memoria(caso)
  local c = {}
  for i = 1, 5000 do c[i] = scheda(i, 7, 0) end
  if not caso.vuota then
    c[3000] = scheda(GIACCA, caso.madre == false and 1 or MADRE, 2)
    c[4500] = scheda(PANT, caso.madre == false and 1 or MADRE_P, 0)
  end
  local zona = 2048 * 0x58
  local tutte = table.concat(c) .. ("\0"):rep(zona * 3 - #c * 0x58 + 4096)
  local mem = {{OGG, string.pack("<I8I8I8I8I8", 0, 26167, INDICE, 26167, ELENCO) .. ("\0"):rep(0x100)},
               {INDICE, string.pack("<I4I4", GIACCA, 2999) .. ("\0"):rep(8192)}, {STATI, string.pack("<I4", 0x668eb5c3) .. ("\1"):rep(0x1000)}}
  if caso.blocchi then
    mem[#mem + 1] = {ELENCO, string.pack("<I8I8I8", BLOCCHI, BLOCCHI + zona, BLOCCHI + zona * 2) .. ("\0"):rep(0x1000)}
    mem[#mem + 1] = {BLOCCHI, tutte}
  else mem[#mem + 1] = {ELENCO, tutte} end
  return function(_, a)
    for _, m in ipairs(mem) do if a >= m[1] and a < m[1] + #m[2] then return m[2]:sub(a - m[1] + 1, a - m[1] + 4096) end end
  end
end
local function gira(leggi, frames)
  fake.reset()
  fake.load(kit.mod)
  local n = 0
  fake.memory = setmetatable({}, {__index = function(...) n = n + 1 return leggi(...) end})
  fake.frame(frames or 20000)
  return fake.files["rapporto.txt"] or "", n
end
for _, caso in ipairs({{"a blocchi", true}, {"in fila", false}}) do
  local t = gira(memoria({blocchi = caso[2]}))
  check("elenco " .. caso[1] .. ": trova giacca", t:find("SCHEDA giacca in %x+: 602c19c7") ~= nil)
  check("elenco " .. caso[1] .. ": trova pantaloni", t:find("SCHEDA pantaloni in") ~= nil)
  check("elenco " .. caso[1] .. ": legge gli stati della giacca", t:find("STATO 1") ~= nil and not t:find("ERRORE"))
  check("elenco " .. caso[1] .. ": al primo tentativo", t:find("FINE tentativo 1, letture %d+, giacca si, pantaloni si") ~= nil and not t:find("tentativo 2"))
end
local t, n = gira(memoria({blocchi = true, vuota = true}))
check("nomi solo nell'indice: lo dice ma non e' un successo", t:find("NOME giacca") ~= nil and not t:find("SCHEDA") and t:find("giacca no") ~= nil)
check("riprova tre volte e poi smette", t:find("FINE tentativo 3") ~= nil and not t:find("tentativo 4") and n <= 12100, n)
t = gira(memoria({blocchi = true, madre = false}))
check("madre sbagliata: non la conta come scheda", not t:find("SCHEDA") and t:find("NOME giacca") ~= nil)
t = gira(function() error("lettura rifiutata") end)
check("letture rifiutate: nessun errore", t:find("OGGETTO non leggibile") ~= nil and not t:find("ERRORE"))
local f = assert(io.open(kit.mod .. "/main.lua")):read("a")
check("non scrive e non cambia i vestiti", not f:find("mem_write") and not f:find("worn_equip") and not f:find("worn_remove"))
kit.done()
