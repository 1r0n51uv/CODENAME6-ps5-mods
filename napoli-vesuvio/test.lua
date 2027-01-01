local kit = dofile(os.getenv("ROOT") .. "/tools/testkit.lua")
local fake, check = kit.fake, kit.check
local GIACCA, PANT, MADRE, CANOTTA, ALTRO = 0xc7192c60, 0xf2038834, 0xea96a76d, 0xce72ae4b, 0x11112222
local TAB, STATI, PONTE, ZONA = 0x900000000, 0x910000000, 0x920000000, 0xe87c1d8 - 0x200

-- Memoria finta: 3000 schede da 88 byte ordinate per nome, raggiunte in modo diretto o passando da un altro puntatore.
local function memoria(ponte, tabella)
  local hs, used = {}, {}; math.randomseed(7)
  for _, h in ipairs({GIACCA, PANT, MADRE, CANOTTA, ALTRO}) do hs[#hs + 1] = h used[h] = true end
  while #hs < 3000 do local h = math.random(1, 0xffffffff) if not used[h] then used[h] = true hs[#hs + 1] = h end end
  table.sort(hs)
  local c = {}
  for i, h in ipairs(hs) do local n = h == MADRE and 2 or 0
    c[i] = string.pack("<I4I4I4I4I8", h, 0, n, n, n > 0 and STATI or 0) .. ("\0"):rep(0x58 - 24) end
  local z = ("\0"):rep(0x218) .. string.pack("<I8I8", ponte and PONTE or TAB, 0xdeadbeef000) .. ("\0"):rep(0x2000)
  local mem = {{ZONA, z}, {PONTE, ("\0"):rep(16) .. string.pack("<I8", TAB) .. ("\0"):rep(0x900)}}
  if tabella then mem[#mem + 1] = {TAB, table.concat(c)} mem[#mem + 1] = {STATI, string.pack("<I4", 0x668eb5c3) .. ("\1"):rep(0xb8 * 2 - 4)} end
  return function(_, a)      -- il gioco finto taglia alla lunghezza chiesta, al massimo 4096 byte
    for _, m in ipairs(mem) do if a >= m[1] and a < m[1] + #m[2] then return m[2]:sub(a - m[1] + 1, a - m[1] + 4096) end end
  end
end
local function gira(leggi)
  if fake.files then fake.files["rapporto.txt"] = nil end
  fake.load(kit.mod)
  fake.worn[fake.player] = {{item = ALTRO, category = 5}}
  fake.memory = setmetatable({}, {__index = leggi})
  for _ = 1, 4000 do fake.frame(1) if fake.files["rapporto.txt"] then break end end
  return fake.files["rapporto.txt"] or ""
end
for _, caso in ipairs({{"diretta", false}, {"con un passaggio in piu'", true}}) do
  local t = gira(memoria(caso[2], true))
  for _, n in ipairs({"giacca", "pantaloni", "giacca madre", "canottiera", "indossato"}) do
    check("tabella " .. caso[1] .. ": trova " .. n, t:find("SCHEDA %x+ " .. n .. " in") ~= nil) end
  check("tabella " .. caso[1] .. ": legge gli stati", t:find("STATO 1") ~= nil and not t:find("ERRORE"))
end
local t = gira(memoria(false, false))
check("senza tabella finisce e lo dice", t:find("FINE letture %d+ trovata false") ~= nil)
t = gira(function() error("lettura rifiutata") end)
check("letture rifiutate: nessun errore", t:find("FINE") ~= nil and not t:find("ERRORE"))
local f = assert(io.open(kit.mod .. "/main.lua")):read("a")
check("non scrive e non cambia i vestiti", not f:find("mem_write") and not f:find("worn_equip") and not f:find("worn_remove"))
kit.done()
