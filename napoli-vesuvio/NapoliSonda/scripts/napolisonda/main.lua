-- Sonda in sola lettura: cerca le schede di giacca e pantaloni e scrive un rapporto. Non cambia nulla nel gioco.
-- 0.1.0 cercava una tabella ordinata e non le ha trovate. Dal suo rapporto: l'oggetto delle schede e' a OBJECT, con un
-- indice a +0x10 e un elenco diviso in blocchi a +0x20. Come sono fatti dentro e' una deduzione, quindi qui non si
-- suppone niente: si scorrono i byte cercando i due nomi, e una scheda vale solo se ha la "madre" giusta.
local OBJECT, LOOKUP = 0xe87c1c8, 0x7c6a30                  -- 01.003.001: oggetto e funzione che cerca una scheda
local CARD, STATE, PAGE, BLOCK = 0x58, 0xb8, 4096, 2048
local MOST, TRIES, AGAIN_MS = 4000, 3, 60000                -- letture per tentativo, tentativi, pausa fra uno e l'altro
local WANT = {{name = "giacca", id = 0xc7192c60, mother = 0xea96a76d}, {name = "pantaloni", id = 0xf2038834, mother = 0x555a7174}}
local out, reads, hits = {}, 0, 0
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
local function card(w, a, c)
  w.found = a
  say("SCHEDA %s in %x: %s", w.name, a, hex(c))
  local n, st = u32(c, 0xc), u64(c, 0x10)
  for i = 0, math.min(n, 13) - 1 do
    local s = rd(st + i * STATE, STATE)
    if not s then say("  STATO %d non leggibile", i) break end
    say("  STATO %d: %s", i, hex(s))
  end
end
-- Ogni punto fra A e A + SIZE in cui compare uno dei due nomi.
local function scan(what, a, size)
  local got = 0
  for o = 0, size - 1, PAGE do
    local s = rd(a + o, PAGE)
    if s then
      got = got + 1
      for _, w in ipairs(WANT) do
        local at = s:find(string.pack("<I4", w.id), 1, true)
        while at do
          local where = a + o + at - 1
          local c = (at - 1) % 4 == 0 and rd(where, CARD)
          if c and u32(c, 4) == w.mother then
            if not w.found then card(w, where, c) end
          elseif c and hits < 24 then
            hits = hits + 1
            say("NOME %s in %x (%s +%x): %s", w.name, where, what, where - a, hex(c))
          end
          at = s:find(string.pack("<I4", w.id), at + 1, true)
        end
      end
    end
  end
  say("LETTO %s da %x: %d pagine su %d", what, a, got, (size + PAGE - 1) // PAGE)
end
local function all() return WANT[1].found and WANT[2].found and true or false end
local function attempt(n)
  reads = 0
  local o = rd(OBJECT, 0x80)
  if not o then say("OGGETTO non leggibile") return end
  say("OGGETTO %x: %s", OBJECT, hex(o))
  local index, list = u64(o, 0x10), u64(o, 0x20)
  if n == 1 then dump("FUNZIONE", LOOKUP, 0x300) dump("INDICE", index, 0x100) dump("ELENCO", list, 0x100) end
  -- l'elenco puo' essere una fila di puntatori a blocchi, oppure le schede stesse
  local heads, blocks = rd(list, 0x200), 0
  for i = 0, heads and 63 or -1 do
    local p = u64(heads, i * 8)
    if all() or not pointer(p) or p % 8 ~= 0 then break end
    blocks = blocks + 1
    scan("blocco " .. i, p, BLOCK * CARD)
  end
  if not all() and blocks == 0 and pointer(list) then scan("elenco", list, 30000 * CARD) end
  if not all() and pointer(index) then scan("indice", index, 35000 * 16) end
end
local function run()
  say("sonda 0.2.0, base %x", vh.game_base())
  for n = 1, TRIES do
    attempt(n)
    say("FINE tentativo %d, letture %d, giacca %s, pantaloni %s", n, reads, WANT[1].found and "si" or "no", WANT[2].found and "si" or "no")
    save()
    if all() then break end
    if n < TRIES then vh.wait(AGAIN_MS) end
  end
  vh.notify(all() and "Napoli Sonda 0.2: giacca e pantaloni trovati" or "Napoli Sonda 0.2: finita, non trovati. Rapporto pronto")
end
vh.after(8000, function()
  local ok, why = pcall(run)
  if not ok then say("ERRORE %s", tostring(why)) save() vh.notify("Napoli Sonda: ERRORE " .. tostring(why):sub(1, 120)) end
end)
