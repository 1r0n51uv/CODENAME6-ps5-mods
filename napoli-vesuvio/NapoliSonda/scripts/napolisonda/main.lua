-- Sonda in sola lettura: cerca le schede dei capi (88 byte l'una) e scrive un rapporto. Non cambia nulla nel gioco.
local STARTS = {0xe87c1d8, 0xe87c208}                       -- posizione stimata nella 1.003.001
local AROUND, CARD, MOST = 0x1000, 0x58, 6000
local WANT = {[0xc7192c60] = "giacca", [0xf2038834] = "pantaloni", [0xea96a76d] = "giacca madre", [0xce72ae4b] = "canottiera"}
local out, reads, seen, done = {}, 0, {}, false
local function say(...)
  local line = string.format(...)
  out[#out + 1] = line
  if not line:find("^ZONA") then vh.log("sonda: " .. line:sub(1, 480)) end     -- anche nel log del loader, se il file non si trova
end
local function save() vh.write_file("rapporto.txt", table.concat(out, "\n") .. "\n") end
local function rd(a, n)
  if a < 0x10000 or a >= 1 << 47 then return nil end
  reads = reads + 1
  if reads % 40 == 0 then vh.wait(30) end
  local ok, s = pcall(vh.mem_read, a, n)
  return ok and type(s) == "string" and #s == n and s or nil
end
local function u32(s, o) return (string.unpack("<I4", s, o + 1)) end
local function u64(s, o) return (string.unpack("<I8", s, o + 1)) end
local function hex(s) return (s:gsub(".", function(c) return string.format("%02x", c:byte()) end)) end
local function card(a, why)
  local c = rd(a, CARD); if not c then return end
  say("SCHEDA %08x %s in %x (%s): %s", u32(c, 0), WANT[u32(c, 0)] or "?", a, why, hex(c))
  local n, st = u32(c, 0xc), u64(c, 0x10)
  for i = 0, math.min(n, 13) - 1 do
    local s = rd(st + i * 0xb8, 0xb8); if not s then break end
    say("  STATO %d: %s", i, hex(s))
  end
end
-- 1 = tabella di schede ordinate per nome, a partire da p
local function sorted(p)
  local s = rd(p, CARD * 12); if not s then return false end
  for i = 1, 11 do if u32(s, i * CARD) <= u32(s, (i - 1) * CARD) then return false end end
  return true
end
local function search(p, hash)
  local lo, hi = 0, 1
  while hi < 1 << 20 do
    local s, before = rd(p + hi * CARD, 4), rd(p + (hi // 2) * CARD, 4)
    if not s or not before or u32(s, 0) >= hash or u32(s, 0) < u32(before, 0) then break end
    lo, hi = hi, hi * 2
  end
  while lo <= hi do
    local m = (lo + hi) // 2; local s = rd(p + m * CARD, 4); local v = s and u32(s, 0)
    if v == hash then return p + m * CARD end
    if v and v < hash then lo = m + 1 else hi = m - 1 end
  end
end
local function try(p, from)
  if seen[p] or reads > MOST then return end
  seen[p] = true
  if sorted(p) then
    say("TABELLA ordinata in %x, da %s", p, from)
    for h in pairs(WANT) do local a = search(p, h); if a then done = true; card(a, from) end end
  end
  local s = rd(p, 0x800); if not s then return end
  for o = 0, 0x800 - 4, 4 do if WANT[u32(s, o)] then done = true; card(p + o, from .. " diretta") end end
  return s
end
local function run()
  say("sonda 0.1.0, base %x", vh.game_base())
  local me = vh.native("PLAYER::PLAYER_PED_ID")
  local ok, worn = pcall(vh.ped_worn, me)
  if ok and worn then for _, w in ipairs(worn) do say("INDOSSATO %08x categoria %08x", w.item, w.category); WANT[w.item] = WANT[w.item] or "indossato" end
  else say("capi indossati non letti: %s", tostring(worn)) end
  for _, start in ipairs(STARTS) do
    local a = start - 0x200; local s = rd(a, AROUND)
    say("ZONA %x: %s", a, s and hex(s:sub(1, 0x600)) or "non leggibile")
    if s and not done then
      for o = 0, AROUND - 8, 8 do
        local p = u64(s, o)
        if p >= 0x10000 and p < 1 << 47 and p % 8 == 0 then
          local from = string.format("%x", a + o); local t = try(p, from)
          if t and not done then for q = 0, 0xf8, 8 do local r = u64(t, q); if r >= 0x10000 and r < 1 << 47 and r % 8 == 0 then try(r, from .. string.format("+%x", q)) end end end
        end
        if reads > MOST then say("limite di letture"); break end
      end
    end
  end
  say("FINE letture %d trovata %s", reads, tostring(done)); save()
  vh.log("Napoli Sonda: finita, trovata = " .. tostring(done)); vh.notify(done and "Napoli Sonda: capi trovati" or "Napoli Sonda: finita, rapporto pronto")
end
vh.after(8000, function()
  local ok, why = pcall(run)
  if not ok then say("ERRORE %s", tostring(why)); save(); vh.notify("Napoli Sonda: ERRORE " .. tostring(why):sub(1, 120)) end
end)
