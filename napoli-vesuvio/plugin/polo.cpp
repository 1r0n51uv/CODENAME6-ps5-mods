// PoloNapoli.asi: mette la nostra grafica su una polo di Jason. Touchpad + triangolo (F5) la mette e la toglie.
// Gira in VIModLoader con le funzioni di ViceHook (MIT). Niente libreria C: si compila con clang, vedi compila.sh.
// Ogni scrittura avviene solo se i byte che ci sono gia' sono ESATTAMENTE quelli attesi; se qualcosa non torna si ferma,
// rimette com'era e lo scrive nel log. I file del gioco non si toccano.
#include "sistema.h"
#ifdef IMPRONTE
#include IMPRONTE                                       // prova.sh: una giacca finta
#else
#include "impronte.h"
#endif

namespace {
// ---- 01.003.001, letto sulla console con NapoliSonda 0.3.0 (docs/ps5.md, "Vestiti e texture") ----
constexpr u64 OGGETTO = 0xe87c1c8;
constexpr u32 POLO = 0x9f2b55c2, POLO_MADRE = 0xa3f5b74c, TSHIRTS = 0xb7174333, TINTA = 0xa7c8d8e0, STRATO = 0xdf372e92;
constexpr u32 SENZA_TINTA = 0xfcef23e3, STATI[2] = {0xc6aad2b1, 0x8b3a54bc};
constexpr u64 IMMAGINE = 0x8fa8e2faab6f1938;            // la giacca che nessuno indossa: 2048x2048, BC1 sRGB
constexpr u32 POSTI = 35000, VOCI = 0x90000, TASTO = 0x74;
constexpr u32 PAGINA = 4096, PAGINE_A_GIRO = 6000, GIRI = 3, CONTROLLO_MS = 2000, RICERCA_MS = 10000, ATTESA_MS = 3000, PROVE = 3, PESO_ZONA = 64, TROVATE = 32;

struct Scheda {                                         // 0x58 byte
    u32 nome, madre, posti, stati; u64 stato; u32 categoria, tinta, tinte, strato; u8 resto[0x30];
};
static_assert(sizeof(Scheda) == 0x58, "scheda");
struct Stato { u8 b[0xb8]; };
alignas(16) Stato g_stati[2];

bool g_voglio, g_premuto;
Scheda g_prima; Scheda* g_scheda;                       // com'era, e dove: nullptr = non cambiata

// ---- log ----
struct Riga {
    char t[240]; u32 n = 0;
    Riga& s(const char* p) { while (*p && n < sizeof t - 1) t[n++] = *p++; return *this; }
    Riga& x(u64 v) { char c[16]; int i = 0; do c[i++] = "0123456789abcdef"[v & 15]; while (v >>= 4); while (i && n < sizeof t - 1) t[n++] = c[--i]; return *this; }
    Riga& d(u64 v) { char c[20]; int i = 0; do c[i++] = static_cast<char>('0' + v % 10); while (v /= 10); while (i && n < sizeof t - 1) t[n++] = c[--i]; return *this; }
    void log() { t[n] = 0; logLine(t); }
    void avviso() { log(); showNotification(t); }
};
Riga riga() { Riga r; r.s("Polo Napoli: "); return r; }

// ---- schede ----
u64 leggi64(u64 a) { u64 v = 0; return memRead(reinterpret_cast<void*>(a), &v, 8) ? v : 0; }
Scheda* trova_scheda(u32 nome) {
    static u8 pagina[PAGINA];
    u32 posti = 0;
    const u64 schede = leggi64(OGGETTO + 0x10), voci = leggi64(OGGETTO + 0x20);
    if (!memRead(reinterpret_cast<void*>(OGGETTO + 8), &posti, 4) || posti != POSTI || schede < 0x10000 || voci < 0x10000) return nullptr;
    for (u32 o = 0; o < VOCI; o += PAGINA) {
        if (!memRead(reinterpret_cast<void*>(voci + o), pagina, PAGINA)) continue;
        for (u32 i = 0; i + 4 <= PAGINA; i += 4) {
            u32 v[2]; Scheda s;
            if (*reinterpret_cast<u32*>(pagina + i) != nome || !memRead(reinterpret_cast<void*>(voci + o + i), v, 8) || v[1] >= POSTI) continue;
            const u64 dove = schede + u64{v[1]} * sizeof(Scheda);
            if (memRead(reinterpret_cast<void*>(dove), &s, sizeof s) && s.nome == nome && s.categoria == TSHIRTS) return reinterpret_cast<Scheda*>(dove);
        }
    }
    return nullptr;
}
bool scrivi(void* a, const void* da, u32 n) { return memWrite(a, da, n); }

// Da fare mentre Jason NON ha la polo addosso.
const char* cambia_scheda() {
    if (g_scheda) return nullptr;
    Scheda* const dove = trova_scheda(POLO);
    Scheda s;
    if (!dove || !memRead(dove, &s, sizeof s)) return "scheda della polo non trovata";
    if (s.madre != POLO_MADRE || s.posti || s.stati || s.stato || s.tinta != TINTA || s.strato != STRATO) return "la scheda della polo non e' quella attesa";
    for (int i = 0; i < 2; i++) {                       // solo nome e immagine: il resto viene dalla madre
        memset(&g_stati[i], 0, sizeof(Stato));
        memcpy(g_stati[i].b, &STATI[i], 4), memcpy(g_stati[i].b + 0x10, &IMMAGINE, 8);
        constexpr int UNO[] = {0x28, 0x58, 0x70, 0x88, 0xa0};
        for (const int k : UNO) g_stati[i].b[k] = 1;
    }
    g_prima = s, g_scheda = dove;
    Scheda n = s;
    n.posti = 2, n.stati = 2, n.stato = reinterpret_cast<u64>(g_stati), n.tinta = SENZA_TINTA, n.tinte = 0, n.strato = 0;
    // prima il puntatore, per ultimo il numero di stati
    const bool ok = scrivi(&dove->stato, &n.stato, 8) && scrivi(&dove->posti, &n.posti, 4) && scrivi(&dove->tinta, &n.tinta, 12) && scrivi(&dove->stati, &n.stati, 4);
    riga().s("scheda in ").x(reinterpret_cast<u64>(dove)).s(ok ? " cambiata" : " NON scrivibile").log();
    return ok ? nullptr : "la scheda della polo non si puo' scrivere";
}
void rimetti_scheda() {
    Scheda s;
    Scheda* const dove = g_scheda;
    if (!dove) return;
    g_scheda = nullptr;
    // il gioco puo' averla gia' buttata e riusato il posto: si tocca solo se e' ancora la nostra
    if (!memRead(dove, &s, sizeof s) || s.nome != POLO || s.stato != reinterpret_cast<u64>(g_stati)) return riga().s("la scheda non e' piu' la nostra, non la tocco").log();
    scrivi(&dove->stati, &g_prima.stati, 4), scrivi(&dove->posti, &g_prima.posti, 4), scrivi(&dove->stato, &g_prima.stato, 8), scrivi(&dove->tinta, &g_prima.tinta, 12);
    riga().s("scheda rimessa com'era").log();
}

// ---- texture ----
u64 impronta(const u8* p, u64 n) { u64 h = 0xcbf29ce484222325; while (n--) h = (h ^ *p++) * 0x100000001b3; return h; }
struct Posto { u64 a; u32 livello; } g_posti[TROVATE];
u32 g_quanti;
bool scrivibile(u64 a, u64 n) {
    while (n) {
        Regione r{};
        if (!VirtualQuery(reinterpret_cast<void*>(a), &r, sizeof r) || r.stato != 0x1000 || r.permessi != 4 || !r.misura) return false;
        const u64 resto = r.base + r.misura - a;
        if (resto >= n) return true;
        a += resto, n -= resto;
    }
    return true;
}
void pubblica(u64 a, u64 n) { for (u64 p = a & ~63ull; p < a + n; p += 64) asm volatile("clflush %0" : "+m"(*reinterpret_cast<volatile u8*>(p))); asm volatile("mfence" ::: "memory"); }
// Sovrascrive il livello in A solo se ci sono ancora tutti e soli i byte della giacca.
bool dipingi(u64 a, const Livello& l) {
    if (!scrivibile(a, l.misura) || impronta(reinterpret_cast<const u8*>(a), l.misura) != l.impronta) return false;
    memcpy(reinterpret_cast<void*>(a), g_polo + l.da, l.misura);
    pubblica(a, l.misura);
    return true;
}
void prova(u64 pagina, u64 testa) {
    for (const Ancora& k : ANCORE) {
        if (testa != k.testa || g_quanti == TROVATE || (k.impronta && impronta(reinterpret_cast<const u8*>(pagina), PAGINA) != k.impronta)) continue;
        const Livello& l = LIVELLI[k.livello];
        const u64 a = pagina - (k.da - l.da);
        bool gia = false;
        for (u32 i = 0; i < g_quanti; i++) gia = gia || g_posti[i].a == a;
        if (gia) continue;
        const bool ok = dipingi(a, l);
        riga().s("livello ").d(l.lato).s(" in ").x(a).s(ok ? " dipinto" : " trovato ma diverso dall'atteso").log();
        if (ok) g_posti[g_quanti++] = {a, k.livello};
    }
}
u64 g_lette, g_regioni;
bool intera() { for (u32 i = 0; i < g_quanti; i++) if (LIVELLI[g_posti[i].livello].lato == 2048) return true; return false; }
// Una passata su tutta la memoria scrivibile, a pezzi: si guarda solo l'inizio di ogni pagina. I sei livelli stanno in un
// blocco solo (visto su console): se TUTTA e' falso ci si ferma appena ci sono.
void cerca(bool tutta) {
    g_lette = g_regioni = 0;
    u32 peso = 0;
    for (u64 a = 0x10000; a < 0x7fff00000000 && !g_premuto;) {
        if (!tutta && g_quanti >= sizeof LIVELLI / sizeof *LIVELLI && intera()) return;
        if (peso >= PAGINE_A_GIRO) peso = 0, scriptWait(0);
        Regione r{};
        if (!VirtualQuery(reinterpret_cast<void*>(a), &r, sizeof r) || !r.misura) break;
        const u64 fine = r.base + r.misura;
        peso += PESO_ZONA;
        if (r.stato != 0x1000 || r.permessi != 4 || r.tipo == 0x1000000) { a = fine; continue; }
        g_regioni++;
        u64 p = (a + PAGINA - 1) & ~u64{PAGINA - 1};
        // dopo la pausa la zona si chiede di nuovo: puo' essere cambiata
        for (; p + PAGINA <= fine && peso < PAGINE_A_GIRO; p += PAGINA, peso++, g_lette++) prova(p, *reinterpret_cast<const volatile u64*>(p));
        a = p + PAGINA <= fine ? p : fine;
    }
}
// Il gioco puo' aver ricaricato i suoi byte al posto dei nostri: si ridipinge. Dice quanti posti sono ancora buoni.
u32 ripassa() {
    u32 buoni = 0;
    for (u32 i = 0; i < g_quanti;) {
        const Livello& l = LIVELLI[g_posti[i].livello];
        const u64 a = g_posti[i].a;
        u8 testa[64];
        bool nostro = memRead(reinterpret_cast<void*>(a), testa, 64) && !memcmp(testa, g_polo + l.da, 64);
        if (!nostro && dipingi(a, l)) nostro = true, riga().s("livello ").d(l.lato).s(" ridipinto").log();
        if (nostro) buoni++, i++; else g_posti[i] = g_posti[--g_quanti];
    }
    return buoni;
}

// ---- vestire ----
Ped io() { // PLAYER::PLAYER_PED_ID
    nativeInit(0x6471F11FF69D8A77); const u64* const r = nativeCall(); return {r[0], r[1]}; }
bool indossata(Ped me, Capo* c) {
    static Capo capi[96];
    const int n = pedWornKeys(me, capi, 96);
    for (int i = 0; i < n && i < 96; i++) if (capi[i].nome == POLO && capi[i].ha_chiave) { if (c) *c = capi[i]; return true; }
    return false;
}
// La prima volta il gioco puo' metterci piu' dei 6 secondi che il loader aspetta (visto su console con la 0.1.0): si riprova.
bool rimetti_polo(const Capo& c) {
    for (u32 i = 1; i <= PROVE; i++) {
        if (pedWornEquip(io(), c.chiave)) return true;
        riga().s("polo non rimessa, prova ").d(i).log();
        scriptWait(500);
    }
    return false;
}
// Toglie la polo, chiama FA mentre non e' addosso, e la rimette.
const char* rivesti(const char* (*fa)()) {
    Capo c;
    const Ped me = io();
    if (!indossata(me, &c)) return "Jason non ha addosso la polo";
    if (!pedWornRemove(me, POLO)) return "il gioco non ha tolto la polo";
    const char* const male = fa();
    if (male) rimetti_scheda();
    if (rimetti_polo(c)) return male;
    rimetti_scheda();
    rimetti_polo(c);
    return male ? male : "il gioco non ha rimesso la polo";
}
void togli() {
    if (!g_scheda) return;
    const auto fa = []() -> const char* { rimetti_scheda(); return nullptr; };
    if (const char* const male = rivesti(fa)) riga().s(male).log();
    rimetti_scheda();
}
bool aspetta_polo() {
    for (const u32 inizio = GetTickCount(); GetTickCount() - inizio < ATTESA_MS; scriptWait(0)) if (indossata(io(), nullptr)) return true;
    return false;
}
bool g_ripensaci;                                       // dipinta nei posti di prima: una ricerca completa dice se ce n'e' un'altra
bool metti() {
    g_ripensaci = false;
    riga().s("un momento, sto cercando").avviso();
    if (const char* const male = rivesti(&cambia_scheda)) { riga().s(male).avviso(); return false; }
    for (u32 i = 1; i <= GIRI && !g_premuto; i++) {
        scriptWait(1000);
        // rimessa dopo averla tolta: in memoria ci sono ancora i nostri byte, non quelli della giacca
        if (ripassa() && intera()) g_ripensaci = true; else cerca(false);
        riga().s("giro ").d(i).s(": ").d(g_regioni).s(" zone, ").d(g_lette).s(" pagine, ").d(g_quanti).s(" livelli").log();
        if (g_quanti) { riga().s("polo dipinta").avviso(); return true; }
    }
    if (g_premuto) g_premuto = false, riga().s("interrotta").log();
    else riga().s("texture non trovata, rimetto la polo di prima").avviso();
    return false;
}

void script() {
    riga().s("0.1.1 caricata, touchpad + triangolo la mette e la toglie").log();
    bool addosso = false;
    u32 poi = 0;
    for (;; scriptWait(0)) {
        if (g_premuto) {
            g_premuto = false, g_voglio = !g_voglio;
            if (g_voglio) addosso = g_voglio = metti();
            if (!g_voglio) { const bool c_era = addosso; addosso = false; togli(); if (c_era) riga().s("polo di prima").avviso(); }
            poi = GetTickCount() + CONTROLLO_MS;
        }
        if (!addosso || static_cast<int>(GetTickCount() - poi) < 0) continue;
        poi = GetTickCount() + CONTROLLO_MS;
        if (!aspetta_polo()) {                // ha cambiato maglia: la scheda torna subito com'era
            addosso = g_voglio = false;
            rimetti_scheda();
        } else if (!ripassa() || !intera() || g_ripensaci) {           // il livello piu' grande puo' arrivare dopo, avvicinandosi
            cerca(g_ripensaci);
            g_ripensaci = false;
            poi = GetTickCount() + RICERCA_MS;
        }
    }
}
void tasto(u32 k, u16, u8, int, int, int prima, int su) {
    if (k == TASTO && !prima && !su) g_premuto = true;
}
}

ENTRATA(HMODULE modulo, u32 motivo, void*) {
    if (motivo == 1) keyboardHandlerRegister(&tasto), scriptRegister(modulo, &script);
    if (motivo == 0) rimetti_scheda(), keyboardHandlerUnregister(&tasto), scriptUnregister(modulo);
    return 1;
}
