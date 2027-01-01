-- Valori di partenza di GPS HUD PS5. Di solito non serve toccarli: in gioco, touchpad + X apre il menu.
-- Quello che cambi dal menu viene salvato a parte e vince su questo file.
return {
  KEY         = "F7",     -- apre e chiude il menu (su PS5: touchpad + X)
  MODE_KEY    = "F8",     -- cambia modo senza menu: frecce, linea, spento (touchpad + quadrato)
  DEBUG       = false,    -- la riga di stato in alto
  START       = "frecce", -- modalita' all'avvio: "frecce", "linea" o "spento"

  -- FRECCE: in piedi, sul lato destro della strada
  SIDE        = 5.0,      -- metri a destra del percorso. Piu' alto = piu' a lato. Negativo = a sinistra
  HEIGHT      = 1.8,      -- altezza da terra del centro della freccia, in metri
  SIZE        = 1.8,      -- grandezza della freccia, in metri
  SPACING     = 20,       -- metri tra una freccia e l'altra
  MIN_DIST    = 10,       -- nessuna freccia piu' vicina di cosi'

  -- LINEA: continua, stesa sull'asfalto
  LINE_WIDTH  = 1.4,      -- larghezza, in metri
  LINE_START  = 6,        -- a quanti metri dall'auto comincia
  LINE_OPACITY = 0.6,     -- da 0 a 1

  -- TUTTE E DUE
  MAX_DIST    = 90,       -- fin dove si vedono (aumenta con la velocita')
  MAX_SPEED   = 170,      -- limite massimo di MAX_DIST ad alta velocita'
  OPACITY     = 0.9,      -- opacita' delle frecce, da 0 a 1
  HIDE_BEHIND = true,     -- nasconde cio' che sta dietro auto e palazzi. false se il gioco rallenta
  RAYS        = 4,        -- controlli per fotogramma: meno = piu' leggero, piu' = piu' preciso
  COLOR       = "gioco",  -- "gioco" (come sulla minimappa), viola, rosa, azzurro, verde, arancio, giallo, bianco
}
