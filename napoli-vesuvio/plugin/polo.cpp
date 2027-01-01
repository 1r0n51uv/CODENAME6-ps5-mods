// PoloNapoli.asi: da' la nostra grafica a una polo di Jason, da sola, dall'avvio del gioco. Touchpad + triangolo (F5) la spegne e la riaccende.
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
constexpr u64 BLOCCO = 0x10000, LARGO = 0x400000, DA_QUI = 0x80000000000, VICINO = 0x80200000000, LONTANO = 0x80400000000, FINO = 0x7fff00000000;   // le texture grandi partono a multipli di 64 KB; sulla console fra 0x8007a000000 e 0x8013d400000
constexpr u32 POSTI = 35000, VOCI = 0x90000, TASTO = 0x74;
constexpr u32 PAGINA = 4096, TEMPO_US = 2500, PASSO = 1024, SVELTE_MS = 20000, SPESSO_MS = 250, FERMA_MS = 3000, RICERCA_MS = 5000, PROVE = 3, TROVATE = 32;

struct Scheda {                                         // 0x58 byte
    u32 nome, madre, posti, stati; u64 stato; u32 categoria, tinta, tinte, strato; u8 resto[0x30];
};
static_assert(sizeof(Scheda) == 0x58, "scheda");
struct Stato { u8 b[0xb8]; };
alignas(16) Stato g_stati[2];

bool g_premuto;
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

// Il gioco legge la scheda quando costruisce il vestito: si cambia mentre Jason non ha la polo (a_polo_tolta).
const char* controlla_scheda(Scheda* dove, Scheda* s) {
    if (!dove || !memRead(dove, s, sizeof *s)) return "scheda della polo non trovata";
    const bool attesa = s->madre == POLO_MADRE && !s->posti && !s->stati && !s->stato && s->tinta == TINTA && s->strato == STRATO;
    return attesa ? nullptr : "la scheda della polo non e' quella attesa";
}
const char* cambia_scheda() {
    Scheda* const dove = trova_scheda(POLO);
    Scheda s;
    if (const char* const male = controlla_scheda(dove, &s)) return male;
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
// Quando il gioco ricarica le schede, quella cambiata puo' sparire.
bool scheda_nostra() {
    Scheda s;
    return g_scheda && memRead(g_scheda, &s, sizeof s) && s.nome == POLO && s.stato == reinterpret_cast<u64>(g_stati);
}
void rimetti_scheda() {
    Scheda* const dove = g_scheda;
    const bool nostra = scheda_nostra();
    g_scheda = nullptr;
    if (!dove) return;
    // il gioco puo' averla gia' buttata e riusato il posto: si tocca solo se e' ancora la nostra
    if (!nostra) return riga().s("la scheda non e' piu' la nostra, non la tocco").log();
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
// Sulla console una lettura della memoria video costa circa 20 microsecondi: se ne fanno poche, e non piu' di TEMPO_US per
// fotogramma. Il tempo si prende dal processore: con gli orologi di Windows il loader ferma lo script gia' dopo 1 ms.
u64 tsc() { u32 a, d; asm volatile("rdtsc" : "=a"(a), "=d"(d)); return u64{d} << 32 | a; }
u64 g_da, g_tsc_ms = 1;
void misura_tempo() {
    const u32 inizio = GetTickCount();
    const u64 da = tsc();
    scriptWait(200);
    const u32 ms = GetTickCount() - inizio;
    g_tsc_ms = ms ? (tsc() - da) / ms : 0;
    if (g_tsc_ms < 100000 || g_tsc_ms > 10000000) g_tsc_ms = 1600000;
}
void comincia_tempo() { g_da = tsc(); }
void pausa() { if (tsc() - g_da >= g_tsc_ms * TEMPO_US / 1000) scriptWait(0), comincia_tempo(); }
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
// 64 byte insieme: nella memoria video costano quanto leggerne 8.
__attribute__((target("sse4.1"))) void leggi_riga(u64 a, u64* to) {
    asm volatile("movntdqa (%0), %%xmm0; movntdqa 16(%0), %%xmm1; movntdqa 32(%0), %%xmm2; movntdqa 48(%0), %%xmm3;"
                 "movdqa %%xmm0, (%1); movdqa %%xmm1, 16(%1); movdqa %%xmm2, 32(%1); movdqa %%xmm3, 48(%1)" :: "r"(a), "r"(to) : "xmm0", "xmm1", "xmm2", "xmm3", "memory");
}
// Leggere la memoria video costa molto: dei livelli piccoli si controlla ogni byte, dei grandi 8 byte ogni PASSO.
bool e_la_giacca(u64 a, const Livello& l) {
    if (!scrivibile(a, l.misura) || testa_di(a) != l.testa) return false;
    u64 h = 0xcbf29ce484222325;
    const auto aggiungi = [&h](u64 v) { for (int k = 0; k < 8; k++, v >>= 8) h = (h ^ (v & 255)) * 0x100000001b3; };
    for (u32 i = 0; i < l.misura; i += l.lato < 512 ? 64 : PASSO) {
        if (i % 4096 == 0) { pausa(); if (!scrivibile(a + i, l.misura - i)) return false; }
        if (l.lato >= 512) { aggiungi(testa_di(a + i)); continue; }
        alignas(16) u64 riga64[8];
        leggi_riga(a + i, riga64);
        for (const u64 v : riga64) aggiungi(v);
    }
    return h == l.impronta && scrivibile(a, l.misura) && testa_di(a) == l.testa;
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
// Guarda la memoria scrivibile da A a META a passi di OGNI byte, dove potrebbe iniziare la giacca: una lettura per il livello 64
// e, se LETTURE e' 2, una per il 512.
void cerca_fra(u64 a, u64 meta, u64 ogni, int letture) {
    while (a < meta && !g_premuto) {
        pausa();
        Regione r{};
        if (!VirtualQuery(reinterpret_cast<void*>(a), &r, sizeof r) || !r.misura) return;
        const u64 fine = r.base + r.misura;
        if (r.stato != 0x1000 || r.permessi != 4 || r.tipo == 0x1000000) { a = fine; continue; }
        g_regioni++;
        u64 p = (a + ogni - 1) & ~(ogni - 1), base = 0;
        // dopo ogni gruppo la zona si chiede di nuovo: puo' essere cambiata
        for (u32 n = 0; p + 0x10008 <= fine && p < meta && n < 32 && !base; p += ogni, n++, g_lette++)
            if (testa_di(p + LIVELLI[0].da) == LIVELLI[0].testa || (letture > 1 && testa_di(p + LIVELLI[3].da) == LIVELLI[3].testa)) base = p;
        if (base) trovata(base);
        a = p + 0x10008 <= fine ? p : fine;
    }
}
// In quattro avvii su quattro la texture iniziava a un multiplo di 4 MB, fra 0x80064000000 e 0x8013d400000.
void cerca_svelta(u32 giro) {
    g_lette = g_regioni = 0;
    comincia_tempo();
    if (giro % 4 == 3) cerca_fra(DA_QUI, LONTANO, LARGO / 2, 2);
    else cerca_fra(DA_QUI, VICINO, LARGO, 1);
}
// Solo se la ricerca svelta non trova niente: prima la zona dove stava sulla console, poi il resto.
void cerca() {
    g_lette = g_regioni = 0;
    comincia_tempo();
    cerca_fra(DA_QUI, FINO, BLOCCO, 1);
    if (!g_quanti) cerca_fra(0x10000, DA_QUI, BLOCCO, 1);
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
// Chiama FA mentre Jason non ha la polo addosso: se l'ha, la toglie e poi la rimette, cosi' il gioco rilegge la scheda.
const char* a_polo_tolta(const char* (*fa)()) {
    Capo c;
    const Ped me = io();
    if (!indossata(me, &c)) return fa();
    if (!pedWornRemove(me, POLO)) return "il gioco non ha tolto la polo";
    const char* const male = fa();
    if (rimetti_polo(c)) return male;
    rimetti_scheda();
    rimetti_polo(c);
    return male ? male : "il gioco non ha rimesso la polo";
}
void spegni() {
    if (!g_scheda) return;
    if (const char* const male = a_polo_tolta([]() -> const char* { rimetti_scheda(); return nullptr; })) riga().s(male).log();
    rimetti_scheda();                                   // se non si e' potuta togliere
}

enum Passo { VIA, PRONTA, DIPINTA, SPENTA };
Passo g_passo;
u32 g_poi, g_addosso_da, g_cerco_da, g_giro;
bool g_addosso, g_cercata;
bool scaduto(u32 quando) { return static_cast<int>(GetTickCount() - quando) >= 0; }
void guasto(const char* male) { riga().s(male).s(", mi spengo").avviso(); spegni(); g_passo = SPENTA; }

// La scheda si cambia appena c'e', di solito prima che Jason appaia: cosi' la polo nasce gia' con la nostra immagine.
void prepara_scheda() {
    Scheda* const dove = trova_scheda(POLO);
    Scheda s;
    if (!dove) return;                                  // vestiti non ancora caricati: si riprova
    if (const char* const male = controlla_scheda(dove, &s)) return guasto(male);
    const u32 ora = GetTickCount();
    if (!indossata(io(), nullptr)) g_addosso = false;
    else if (!g_addosso) { g_addosso = true, g_addosso_da = ora; return; }
    else if (ora - g_addosso_da < FERMA_MS) return;     // gia' addosso: non durante il caricamento
    if (const char* const male = a_polo_tolta(&cambia_scheda)) return guasto(male);
    g_addosso = false, g_passo = PRONTA;
    riga().s("pronta").log();
}
void segui_polo() {
    if (!indossata(io(), nullptr)) { g_addosso = false; return; }
    if (!g_addosso) g_addosso = true, g_cercata = false, g_giro = 0, g_cerco_da = GetTickCount();
    // il gioco puo' ricaricare l'immagine altrove: si guarda sempre, costa poco
    const u32 da = GetTickCount();
    ripassa();
    for (u32 i = 0, n = g_quanti; i < n; i++) trovata(g_posti[i].a - LIVELLI[g_posti[i].livello].da);   // i livelli che mancano arrivano dopo
    if (!intera() || g_giro % 4 == 0) cerca_svelta(g_giro);
    if (g_giro++ < 8) riga().s("giro ").d(g_giro).s(", ms ").d(GetTickCount() - da).s(", posti ").d(g_lette).s(", livelli ").d(g_quanti).log();
    if (!g_quanti && !g_cercata && GetTickCount() - g_cerco_da >= SVELTE_MS) {
        g_cercata = true;
        riga().s("ricerca completa").log();
        cerca();
        riga().d(g_regioni).s(" zone, ").d(g_lette).s(" blocchi, ").d(g_quanti).s(" livelli").log();
        if (!g_quanti && !g_premuto) return guasto("immagine non trovata");
    }
    if (intera() && g_passo == PRONTA) g_passo = DIPINTA, riga().s("polo dipinta dopo ms ").d(GetTickCount() - g_cerco_da).log();
}

void script() {
    riga().s("0.1.4 caricata, touchpad + triangolo la spegne e la riaccende").log();
    scegli_disegno();
    misura_tempo();
    g_poi = GetTickCount();
    for (;; scriptWait(0)) {
        if (g_premuto) {
            g_premuto = false, g_poi = GetTickCount(), g_addosso = false;
            if (g_passo == SPENTA) g_passo = VIA, riga().s("accesa").avviso();
            else spegni(), g_passo = SPENTA, riga().s("spenta").avviso();
        }
        if (g_passo == SPENTA || !scaduto(g_poi)) continue;
        if (!scheda_nostra()) g_scheda = nullptr, g_passo = VIA, prepara_scheda();
        if (g_passo == PRONTA || g_passo == DIPINTA) segui_polo();
        g_poi = GetTickCount() + (g_passo == DIPINTA && g_addosso && intera() ? RICERCA_MS : SPESSO_MS);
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
