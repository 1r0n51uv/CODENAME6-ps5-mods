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
constexpr u64 BLOCCO = 0x10000, LARGO = 0x200000, DA_QUI = 0x80000000000, VICINO = 0x80400000000, FINO = 0x7fff00000000;   // le texture grandi partono a multipli di 64 KB; sulla console fra 0x8007a000000 e 0x8013d400000
constexpr u32 POSTI = 35000, VOCI = 0x90000, TASTO = 0x74;
constexpr u32 PAGINA = 4096, TEMPO_US = 2000, PASSO = 1024, GIRI = 3, SVELTE_MS = 20000, CONTROLLO_MS = 2000, RICERCA_MS = 10000, ATTESA_MS = 3000, PROVE = 3, TROVATE = 32;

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

// ---- il disegno: quello di polo.bin, nella cartella PoloNapoli o accanto al plugin, se c'e' ed e' buono; altrimenti quello incluso ----
constexpr u32 DISEGNO = 0x2c0000;
constexpr u64 FIRMA = 0x3150414e4f4c4f50;               // "POLONAP1", nei primi byte del file: li' la texture non ha niente
HMODULE g_modulo;
alignas(64) u8 g_mio[DISEGNO];
const u8* g_disegno = g_polo;
// Falso solo se il file non c'e'.
bool leggi_file(const char16_t* nome) {
    void* const f = CreateFileW(nome, 0x80000000, 1, nullptr, 3, 0, nullptr);
    if (f == reinterpret_cast<void*>(~0ull)) return false;
    long long misura = 0;
    bool ok = GetFileSizeEx(f, &misura) && misura == DISEGNO;
    for (u32 o = 0, n = 0x20000; ok && o < DISEGNO; o += n) {
        u32 letti = 0;
        ok = ReadFile(f, g_mio + o, n = DISEGNO - o < n ? DISEGNO - o : n, &letti, nullptr) && letti == n;
    }
    CloseHandle(f);
    u64 firma;
    memcpy(&firma, g_mio, 8);
    ok = ok && firma == FIRMA;
    if (ok) g_disegno = g_mio, riga().s("uso il disegno di polo.bin").log();
    else riga().s("polo.bin non va bene, uso il disegno incluso").avviso();
    return true;
}
void scegli_disegno() {
    char16_t nome[260];
    u32 n = GetModuleFileNameW(g_modulo, nome, 240);
    if (n <= 4 || n >= 240) return;
    n -= 4;
    const auto prova = [&](u32 da) { const char16_t* const coda = u"\\polo.bin"; for (u32 i = 0; i == 0 || coda[i - 1]; i++) nome[da + i] = coda[i]; return leggi_file(nome); };
    if (prova(n)) return;                               // nella cartella PoloNapoli, che ha il nome del plugin senza ".asi"
    do n--; while (n && nome[n] != u'\\');
    if (!prova(n)) riga().s("nessun polo.bin, uso il disegno incluso").log();   // oppure accanto al plugin
}

// ---- texture ----
// Il lavoro si ferma dopo TEMPO_US per fotogramma: leggere la memoria video e' lento, e la 0.1.1 rallentava il gioco.
long long g_da;
void comincia_tempo() { QueryPerformanceCounter(&g_da); }
void pausa() {
    long long ora;
    QueryPerformanceCounter(&ora);
    if (ora - g_da >= TEMPO_US * 10) scriptWait(0), comincia_tempo();      // un conto ogni 100 ns
}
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
u64 testa_di(u64 a) { return *reinterpret_cast<const volatile u64*>(a); }
// Leggere la memoria video costa molto: dei livelli piccoli si controlla ogni byte, dei grandi 8 byte ogni PASSO.
bool e_la_giacca(u64 a, const Livello& l) {
    if (!scrivibile(a, l.misura) || testa_di(a) != l.testa) return false;
    u64 h = 0xcbf29ce484222325;
    for (u32 i = 0; i < l.misura; i += l.lato < 512 ? 8 : PASSO) { u64 v = testa_di(a + i); for (int k = 0; k < 8; k++, v >>= 8) h = (h ^ (v & 255)) * 0x100000001b3; }
    return h == l.impronta;
}
// Sovrascrive il livello in A solo se ci sono ancora i byte della giacca.
bool dipingi(u64 a, const Livello& l) {
    if (!e_la_giacca(a, l)) return false;
    memcpy(reinterpret_cast<void*>(a), g_disegno + l.da, l.misura);
    pubblica(a, l.misura);
    return true;
}
// BASE sembra l'inizio della giacca: si provano tutti i suoi livelli.
void trovata(u64 base) {
    for (u32 i = 0; i < sizeof LIVELLI / sizeof *LIVELLI && g_quanti < TROVATE; i++) {
        const Livello& l = LIVELLI[i];
        const u64 a = base + l.da;
        bool gia = false;
        for (u32 k = 0; k < g_quanti; k++) gia = gia || g_posti[k].a == a;
        pausa();
        if (gia || !dipingi(a, l)) continue;
        riga().s("livello ").d(l.lato).s(" in ").x(a).s(" dipinto").log();
        g_posti[g_quanti++] = {a, i};
    }
}
u64 g_lette, g_regioni;
bool intera() { for (u32 i = 0; i < g_quanti; i++) if (LIVELLI[g_posti[i].livello].lato == 2048) return true; return false; }
bool tutti() { return g_quanti >= sizeof LIVELLI / sizeof *LIVELLI && intera(); }
// Guarda la memoria scrivibile da A a META, un blocco da 64 KB ogni OGNI byte. Di ogni blocco bastano due letture: l'inizio (dove partono i livelli
// grandi) e +0x2000 (dove sta il livello 64 se il blocco e' l'inizio della texture).
void cerca_fra(u64 a, u64 meta, u64 ogni, bool tutta) {
    while (a < meta && !g_premuto && (tutta || !tutti())) {
        pausa();
        Regione r{};
        if (!VirtualQuery(reinterpret_cast<void*>(a), &r, sizeof r) || !r.misura) return;
        const u64 fine = r.base + r.misura;
        if (r.stato != 0x1000 || r.permessi != 4 || r.tipo == 0x1000000) { a = fine; continue; }
        g_regioni++;
        u64 p = (a + ogni - 1) & ~(ogni - 1), base = 0;
        // dopo ogni gruppo la zona si chiede di nuovo: puo' essere cambiata
        for (u32 n = 0; p + 0x2008 <= fine && n < 64 && !base; p += ogni, n++, g_lette++) {
            const u64 t = testa_di(p);
            for (const Livello& l : LIVELLI) if (l.da % BLOCCO == 0 && t == l.testa) base = p - l.da;
            if (testa_di(p + LIVELLI[0].da) == LIVELLI[0].testa) base = p;
            // a passi larghi gli altri livelli non si incontrano: si guarda dove sarebbero
            if (ogni == LARGO) for (const Livello& l : LIVELLI) if (p + l.da + 8 <= fine && testa_di(p + l.da) == l.testa) base = p;
        }
        if (base) trovata(base);
        a = p + 0x2008 <= fine ? p : fine;
    }
}
// Solo se la ricerca svelta non trova niente: prima la zona dove stava sulla console, poi il resto.
void cerca() {
    g_lette = g_regioni = 0;
    comincia_tempo();
    cerca_fra(DA_QUI, FINO, BLOCCO, false);
    cerca_fra(0x10000, DA_QUI, BLOCCO, false);
}
// Sulla console l'inizio della texture era sempre a un multiplo di 4 MB: guardare solo quelli costa pochissimo.
void cerca_svelta(bool tutta) {
    g_lette = g_regioni = 0;
    comincia_tempo();
    cerca_fra(DA_QUI, VICINO, LARGO, tutta);
}
// Il gioco puo' aver ricaricato i suoi byte al posto dei nostri: si ridipinge. Dice quanti posti sono ancora buoni.
u32 ripassa() {
    comincia_tempo();
    u32 buoni = 0;
    for (u32 i = 0; i < g_quanti;) {
        const Livello& l = LIVELLI[g_posti[i].livello];
        const u64 a = g_posti[i].a;
        u8 testa[64];
        bool nostro = memRead(reinterpret_cast<void*>(a), testa, 64) && !memcmp(testa, g_disegno + l.da, 64);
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
    const u32 inizio = GetTickCount();
    for (u32 i = 1; i <= PROVE; i++) {
        if (pedWornEquip(io(), c.chiave)) return riga().s("polo rimessa dopo ms ").d(GetTickCount() - inizio).log(), true;
        riga().s("polo non rimessa, prova ").d(i).s(" dopo ms ").d(GetTickCount() - inizio).log();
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
    const u32 inizio = GetTickCount();
    const auto fatta = [&]() { riga().s("polo dipinta dopo ms ").d(GetTickCount() - inizio).log(); riga().s("polo dipinta").avviso(); return true; };
    // il gioco puo' metterci qualche secondo a caricare l'immagine: si prova spesso, quasi gratis
    while (!g_premuto && GetTickCount() - inizio < SVELTE_MS) {
        // rimessa dopo averla tolta: in memoria ci sono ancora i nostri byte, non quelli della giacca
        if (ripassa() && intera()) { g_ripensaci = true; return fatta(); }
        cerca_svelta(false);
        if (intera()) return fatta();
        scriptWait(250);
    }
    if (g_quanti && !g_premuto) return fatta();
    for (u32 i = 1; i <= GIRI && !g_premuto; i++) {
        cerca();
        riga().s("giro ").d(i).s(": ").d(g_regioni).s(" zone, ").d(g_lette).s(" blocchi, ").d(g_quanti).s(" livelli").log();
        if (g_quanti) return fatta();
        scriptWait(1000);
    }
    if (g_premuto) g_premuto = false, riga().s("interrotta").log();
    else riga().s("texture non trovata, rimetto la polo di prima").avviso();
    return false;
}

void script() {
    riga().s("0.1.3 caricata, touchpad + triangolo la mette e la toglie").log();
    scegli_disegno();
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
            cerca_svelta(g_ripensaci);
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
    if (motivo == 1) g_modulo = modulo, keyboardHandlerRegister(&tasto), scriptRegister(modulo, &script);
    if (motivo == 0) rimetti_scheda(), keyboardHandlerUnregister(&tasto), scriptUnregister(modulo);
    return 1;
}
