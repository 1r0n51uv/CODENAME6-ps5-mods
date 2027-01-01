-- Sonda in sola lettura: cerca la scheda della polo che Jason ha addosso e scrive un rapporto. Non cambia nulla nel gioco.
-- Si puo' cambiare maglia mentre gira: ogni maglia nuova viene cercata. L'oggetto delle schede e' a OBJECT, con un
-- indice a +0x10 e un elenco diviso in blocchi a +0x20. Come sono fatti dentro e' una deduzione, quindi qui non si
-- suppone niente: si scorrono i byte cercando il nome, e una scheda vale solo se ha la categoria giusta.
local OBJECT, LOOKUP = 0xe87c1c8, 0x7c6a30                  -- 01.003.001: oggetto e funzione che cerca una scheda
-- Non si sa in quale categoria il gioco mette le polo: si guardano tutte queste.
local KINDS = {[0xb7174333] = "tshirts", [0x1b3e549c] = "shirts", [0xd0c4e8d3] = "altshirts", [0x690ffee0] = "sweatshirts"}
local CARD, STATE, PAGE, BLOCK = 0x58, 0xb8, 4096, 2048
local MOST, LOOK_MS, LOOKS, TOPS = 4000, 10000, 180, 8       -- letture per ricerca; ogni quanto, quante volte e quante maglie
local out, reads = {}, 0
local function say(...)
  local line = string.format(...)
  out[#out + 1] = line
  vh.log("sonda: " .. line:sub(1, 480))                     -- anche nel log del loader, se il file non si trova
end
local function save() vh.write_file("rapporto.txt", table.concat(out, "\n") .. "\n") end
local function pointer(a) return a >= 0x10000 and a < 1 << 47 end
local function rd(a, n)
  if not pointer(a) or reads >= MOST then return nil end
  reads = reads + 1
  if reads % 20 == 0 then vh.wait(30) end
  local ok, s = pcall(vh.mem_read, a, n)
  return ok and type(s) == "string" and #s == n and s or nil
end
local function u32(s, o) return (string.unpack("<I4", s, o + 1)) end
local function u64(s, o) return (string.unpack("<I8", s, o + 1)) end
local function hex(s) return (s:gsub(".", function(c) return string.format("%02x", c:byte()) end)) end
local function dump(what, a, n)
  for o = 0, n - 1, 0x80 do
    local s = rd(a + o, 0x80)
    say("%s %x: %s", what, a + o, s and hex(s) or "non leggibile")
    if not s then return end
  end
end
local function card(id, a, c)
  say("SCHEDA %08x in %x: %s", id, a, hex(c))
  local n, st = u32(c, 0xc), u64(c, 0x10)
  for i = 0, math.min(n, 16) - 1 do
    local s = rd(st + i * STATE, STATE)
    if not s then say("  STATO %d non leggibile", i) break end
    say("  STATO %d: %s", i, hex(s))
  end
end
-- La scheda di ID fra A e A + SIZE, o nil. Gli altri punti in cui compare il nome finiscono nel rapporto.
local function scan(what, a, size, id, kind, hits)
  local want, got = string.pack("<I4", id), 0
  for o = 0, size - 1, PAGE do
    local s = rd(a + o, PAGE)
    got = got + (s and 1 or 0)
    local at = s and s:find(want, 1, true)
    while at do
      local where = a + o + at - 1
      local c = (at - 1) % 4 == 0 and rd(where, CARD)
      if c and u32(c, 0x18) == kind then return where, c end
      if c and hits.n < 8 then
        hits.n = hits.n + 1
        say("NOME %08x in %x (%s +%x): %s", id, where, what, where - a, hex(c))
      end
      at = s:find(want, at + 1, true)
    end
  end
  if got == 0 then say("%s %x non leggibile", what, a) end
end
local first = true
local function find(id, kind)
  reads = 0
  local o, hits = rd(OBJECT, 0x80), {n = 0}
  if not o then say("OGGETTO non leggibile") return end
  local index, list = u64(o, 0x10), u64(o, 0x20)
  if first then
    first = false
    say("OGGETTO %x: %s", OBJECT, hex(o))
    dump("FUNZIONE", LOOKUP, 0x300) dump("INDICE", index, 0x100) dump("ELENCO", list, 0x100)
  end
  -- l'elenco puo' essere una fila di puntatori a blocchi, oppure le schede stesse
  local heads, blocks = rd(list, 0x200), 0
  for i = 0, heads and 63 or -1 do
    local p = u64(heads, i * 8)
    if not pointer(p) or p % 8 ~= 0 then break end
    blocks = blocks + 1
    local a, c = scan("blocco " .. i, p, BLOCK * CARD, id, kind, hits)
    if a then return a, c end
  end
  if blocks == 0 and pointer(list) then
    local a, c = scan("elenco", list, 30000 * CARD, id, kind, hits)
    if a then return a, c end
  end
  if pointer(index) then return scan("indice", index, 35000 * 16, id, kind, hits) end
end
-- La scheda e quelle da cui eredita (la "madre" a +4).
local function read_top(id, kind)
  local ok, depth = false, 0
  while id ~= 0 and depth < 4 do
    local a, c = find(id, kind)
    say("FINE %08x livello %d, letture %d, %s", id, depth, reads, a and "trovata" or "non trovata")
    if not a then break end
    card(id, a, c)
    ok, id, depth = true, u32(c, 4), depth + 1
  end
  return ok
end
local function run()
  say("sonda 0.3.0, base %x", vh.game_base())
  local seen, count, told = {}, 0, false
  for _ = 1, LOOKS do
    local me = vh.native("PLAYER::PLAYER_PED_ID")
    local ok, worn = pcall(vh.ped_worn, me)
    local any = false
    for _, w in ipairs(ok and type(worn) == "table" and worn or {}) do
      if KINDS[w.category] then
        any = true
        if not seen[w.item] then
          seen[w.item], count = true, count + 1
          say("MAGLIA %d: %08x %s", count, w.item, KINDS[w.category])
          local found = read_top(w.item, w.category)
          save()
          vh.notify(string.format("Napoli Sonda 0.3: maglia %d %s", count, found and "letta" or "non trovata"))
        end
      end
    end
    if not any and not told then
      told = true
      for _, w in ipairs(ok and type(worn) == "table" and worn or {}) do say("INDOSSATO %08x categoria %08x", w.item, w.category) end
      save()
      vh.notify("Napoli Sonda 0.3: metti una polo a Jason")
    end
    if count >= TOPS then break end
    vh.wait(LOOK_MS)
  end
  say("FINE, maglie viste %d", count) save()
end
vh.after(8000, function()
  local ok, why = pcall(run)
  if not ok then say("ERRORE %s", tostring(why)) save() vh.notify("Napoli Sonda: ERRORE " .. tostring(why):sub(1, 120)) end
end)
