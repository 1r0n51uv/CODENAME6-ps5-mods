// Prova la logica di polo.cpp su Linux, con un gioco finto. Si lancia con prova.sh.
#include "polo.cpp"
extern "C" { int printf(const char*, ...); void* mmap(void*, unsigned long, int, int, int, long); void abort(); char* strstr(const char*, const char*); char* strcpy(char*, const char*); char* strcat(char*, const char*); extern const u8 g_giacca[]; }

struct Fine {};
struct Zona { u64 a, n; bool si_scrive; };
constexpr u64 SCHEDE = 0x20000000, TABELLA = 0x21000000, MEM = 0x80085000000, FISSA = 0x31000000;
constexpr u32 POS = 1234;
Zona zone[] = {{OGGETTO & ~0xfffull, 0x1000, true}, {SCHEDE, 0x400000, true}, {TABELLA, 0x90000, true}, {MEM, 0xc00000, true}, {FISSA, 0x300000, false}};
char registro[65536]; int avvisi, passo, tolte, messe, chiamate; u32 orologio; u64 argomento, ris[2] = {7, 9};
bool addosso_ora, rifiuta_togli, scheda_ferma; int rifiuta_metti; void (*regia)(); int male;
u8 nota[12] = {1, 2, 3};
Scheda& carta() { return *reinterpret_cast<Scheda*>(SCHEDE + u64{POS} * 0x58); }
Zona* di(u64 a, u64 n) { for (Zona& z : zone) if (a >= z.a && a + n <= z.a + z.n) return &z; return nullptr; }
#define OK(x) ((x) ? (void)0 : (void)(male++, printf("  NO riga %d: %s\n", __LINE__, #x)))

void scriptRegister(HMODULE, void (*)()) {} void scriptUnregister(HMODULE) {}
void scriptWait(unsigned long ms) { orologio += ms ? ms : 16; if (++chiamate > 200000) printf("gira a vuoto\n"), abort(); regia(); }
void nativeInit(u64 h) { argomento = h; } u64* nativeCall() { if (argomento != 0x6471F11FF69D8A77) abort(); return ris; }
void keyboardHandlerRegister(Tasto*) {} void keyboardHandlerUnregister(Tasto*) {}
void showNotification(const char*) { avvisi++; } void logLine(const char* t) { strcat(registro, t), strcat(registro, "\n"); }
int memRead(const void* p, void* to, u64 n) { const u64 a = reinterpret_cast<u64>(p); if (n > 4096 || (!di(a, n) && !(a >= reinterpret_cast<u64>(g_stati) && a < reinterpret_cast<u64>(g_stati + 2)))) return 0; memcpy(to, p, n); return 1; }
int memWrite(void* to, const void* da, u64 n) { const Zona* z = di(reinterpret_cast<u64>(to), n); if (!z || !z->si_scrive || n > 4096 || scheda_ferma) return 0; OK(!addosso_ora); memcpy(to, da, n); return 1; }
const u8* file_finto; long long misura_file, letto_file;
u32 GetModuleFileNameW(HMODULE, char16_t* o, u32) { const char* s = "C:\\gioco\\mods\\polonapoli.asi"; u32 n = 0; for (; s[n]; n++) o[n] = static_cast<char16_t>(s[n]); o[n] = 0; return n; }
bool file_fuori;
void* CreateFileW(const char16_t* n, u32, u32, void*, u32, u32, void*) {
    const char* s = file_fuori ? "C:\\gioco\\mods\\polo.bin" : "C:\\gioco\\mods\\polonapoli\\polo.bin"; letto_file = 0;
    for (u32 i = 0; s[i] || n[i]; i++) if (static_cast<char16_t>(s[i]) != n[i]) return reinterpret_cast<void*>(~0ull);
    return file_finto ? &letto_file : reinterpret_cast<void*>(~0ull);
}
int GetFileSizeEx(void*, long long* o) { *o = misura_file; return 1; } int CloseHandle(void*) { return 1; }
int ReadFile(void*, void* a, u32 n, u32* fatti, void*) { memcpy(a, file_finto + letto_file, n); letto_file += n; *fatti = n; return 1; }
int pedWornKeys(Ped p, Capo* o, int) { OK(p.a == 7 && p.b == 9); o[0] = {5, 6, {}, 1}; if (!addosso_ora) return 1; o[1] = {POLO, TSHIRTS, {}, 1}; memcpy(o[1].chiave, nota, 12); return 2; }
int pedWornRemove(Ped, u32 i) { OK(i == POLO); if (rifiuta_togli) return 0; addosso_ora = false; tolte++; return 1; }
int pedWornEquip(Ped, const u8* k) { OK(!memcmp(k, nota, 12)); if (rifiuta_metti) { rifiuta_metti--; return 0; } addosso_ora = true; messe++; return 1; }
unsigned long GetTickCount() { return orologio; }
u64 VirtualQuery(const void* p, Regione* r, u64) {
    const u64 a = reinterpret_cast<u64>(p); *r = {}; r->base = a; u64 fine = 0x7fffffff0000; if (a >= fine) return 0;
    for (const Zona& z : zone) { if (a >= z.a && a < z.a + z.n) { r->misura = z.a + z.n - a, r->stato = 0x1000, r->permessi = z.si_scrive ? 4 : 2, r->tipo = 0x20000; return 48; } if (z.a > a && z.a < fine) fine = z.a; }
    r->misura = fine - a, r->stato = 0x10000, r->permessi = 1; return 48;
}

const u32 L2048 = 5, L64 = 0;
u8* const intero = reinterpret_cast<u8*>(MEM + 0x400000); u8* const altrove = intero + 0x400000; u8* const grande = intero + 0xb0000; u8* const piccolo = intero + 0x2000;
void giacca(u8* dove, u32 l) { memcpy(dove, g_giacca + LIVELLI[l].da, LIVELLI[l].misura); }
bool nostra(const u8* dove, u32 l) { return !memcmp(dove, g_polo + LIVELLI[l].da, LIVELLI[l].misura); }
bool originale() { return !memcmp(&carta(), &g_prima, sizeof(Scheda)); }
bool nel_log(const char* t) { return strstr(registro, t); }
void premi() { tasto(TASTO, 0, 0, 0, 0, 0, 0); tasto(TASTO, 0, 0, 0, 0, 1, 1); }
void prepara() {
    for (const Zona& z : zone) memset(reinterpret_cast<void*>(z.a), 0, z.n);
    *reinterpret_cast<u32*>(OGGETTO + 8) = POSTI, *reinterpret_cast<u64*>(OGGETTO + 0x10) = SCHEDE, *reinterpret_cast<u64*>(OGGETTO + 0x20) = TABELLA;
    u32* const v = reinterpret_cast<u32*>(TABELLA + 12 * 777); v[0] = POLO, v[1] = POS, v[2] = 1;
    Scheda& s = carta(); s.nome = POLO, s.madre = POLO_MADRE, s.categoria = TSHIRTS, s.tinta = TINTA, s.strato = STRATO, s.tinte = 0x01; g_prima = s;
    file_finto = nullptr, g_disegno = g_polo, g_scheda = nullptr, g_quanti = 0, g_passo = VIA, g_addosso = g_cercata = g_premuto = false, registro[0] = 0, avvisi = passo = tolte = messe = chiamate = 0;
    addosso_ora = true, rifiuta_togli = scheda_ferma = false, rifiuta_metti = 0; giacca(grande, L2048), giacca(piccolo, L64); giacca(reinterpret_cast<u8*>(FISSA), L2048);
}
void gira(const char* nome, void (*r)()) { const int p = male; regia = r; try { script(); } catch (Fine) {} printf("%s %s\n", male == p ? "ok" : "NO", nome); if (male != p) printf("%s", registro); }

int main() {
    for (const Zona& z : zone) if (mmap(reinterpret_cast<void*>(z.a), z.n, 3, 0x100022, -1, 0) != reinterpret_cast<void*>(z.a)) return 2;
    prepara(); addosso_ora = false; gira("parte da sola prima che Jason abbia la polo: niente tolto o rimesso", [] {
        if (passo == 0 && nel_log("pronta")) { passo++; OK(carta().stati == 2 && !memcmp(grande, g_giacca + LIVELLI[5].da, 4096)); addosso_ora = true; chiamate = 0; }
        if (passo == 1 && nel_log("polo dipinta")) { OK(nostra(grande, L2048) && nostra(piccolo, L64) && !tolte && !messe && !avvisi && chiamate < 40);
            const Scheda& s = carta(); OK(s.stati == 2 && s.posti == 2 && s.stato == reinterpret_cast<u64>(g_stati) && s.tinta == SENZA_TINTA && !s.strato && !s.tinte && s.nome == POLO && s.madre == POLO_MADRE && s.categoria == TSHIRTS);
            OK(*reinterpret_cast<u32*>(g_stati[1].b) == STATI[1] && *reinterpret_cast<u64*>(g_stati[1].b + 16) == IMMAGINE && g_stati[1].b[0xa0] == 1);
            OK(!memcmp(reinterpret_cast<u8*>(FISSA), g_giacca + LIVELLI[5].da, 4096)); throw Fine{}; } });
    prepara(); gira("polo gia' addosso: la rimette una volta, il tasto spegne e riaccende", [] {
        if (passo == 0 && nel_log("polo dipinta")) { passo++; OK(nostra(grande, L2048) && addosso_ora && tolte == 1 && messe == 1); giacca(piccolo, L64); chiamate = 0; }
        if (passo == 1 && nel_log("ridipinto")) { passo++; OK(nostra(piccolo, L64)); premi(); chiamate = 0; }
        if (passo == 2 && chiamate > 400) { passo++; OK(originale() && addosso_ora && tolte == 2 && messe == 2 && avvisi == 1 && !g_scheda); registro[0] = 0; premi(); chiamate = 0; }
        if (passo == 3 && nel_log("polo dipinta")) { passo++; OK(carta().stati == 2 && addosso_ora && tolte == 3 && messe == 3); giacca(altrove + 0x2000, L64); chiamate = 0; }
        if (passo == 4 && chiamate > 1600) { OK(nostra(altrove + 0x2000, L64)); throw Fine{}; } });
    prepara(); reinterpret_cast<u32*>(TABELLA + 12 * 777)[0] = 0; gira("vestiti non ancora caricati: aspetta in silenzio", [] {
        if (passo == 0 && chiamate > 2000) { passo++; OK(originale() && !avvisi); reinterpret_cast<u32*>(TABELLA + 12 * 777)[0] = POLO; }
        if (nel_log("polo dipinta")) throw Fine{}; });
    prepara(); gira("il gioco ricarica le schede: la cambia di nuovo", [] {
        if (passo == 0 && nel_log("polo dipinta")) { passo++; carta() = g_prima; chiamate = 0; }
        if (passo == 1 && chiamate > 1200) { OK(carta().stati == 2 && addosso_ora && tolte == 2 && messe == 2); throw Fine{}; } });
    prepara(); gira("se la texture cambia posto la ritrova", [] {
        if (passo == 0 && nel_log("polo dipinta")) { passo++; memset(grande, 0, 2097152), memset(piccolo, 0, 2048); giacca(altrove + 0xb0000, L2048), giacca(altrove + 0x2000, L64); chiamate = 0; }
        if (passo == 1 && chiamate > 800) { OK(nostra(altrove + 0xb0000, L2048) && g_quanti == 2); throw Fine{}; } });
    prepara(); memset(grande, 0, 2097152); gira("il livello grande arriva dopo e viene dipinto", [] {
        if (passo == 0 && nel_log("livello 64")) { passo++; giacca(grande, L2048); chiamate = 0; }
        if (passo == 1 && chiamate > 60) { OK(nostra(grande, L2048) && g_quanti == 2); throw Fine{}; } });
    prepara(); gira("cambia maglia e poi la rimette: resta pronta", [] {
        if (passo == 0 && nel_log("polo dipinta")) { passo++; addosso_ora = false; chiamate = 0; }
        if (passo == 1 && chiamate > 800) { passo++; OK(carta().stati == 2 && !avvisi); memset(grande, 0, 2097152); giacca(altrove + 0xb0000, L2048), giacca(altrove + 0x2000, L64); addosso_ora = true; chiamate = 0; }
        if (passo == 2 && chiamate > 60) { OK(nostra(altrove + 0xb0000, L2048) && tolte == 1); throw Fine{}; } });
    prepara(); memset(grande, 0, 2097152), memset(piccolo, 0, 2048); gira("texture assente: torna tutto com'era", [] {
        if (g_passo == SPENTA && !g_scheda) { OK(originale() && addosso_ora && avvisi == 1 && nel_log("ricerca completa")); throw Fine{}; } });
    prepara(); piccolo[1500] ^= 1; grande[1024 * 977] ^= 1; gira("un byte diverso: non dipinge", [] {
        if (g_passo == SPENTA && !g_scheda) { OK(grande[0] == g_giacca[LIVELLI[5].da] && !memcmp(piccolo, g_giacca + LIVELLI[0].da, 1000) && originale()); throw Fine{}; } });
    prepara(); carta().strato = 3; g_prima = carta(); gira("scheda inattesa: non scrive", [] { if (chiamate > 500) { OK(nel_log("non e' quella attesa") && originale() && addosso_ora && avvisi == 1 && !tolte); throw Fine{}; } });
    prepara(); *reinterpret_cast<u32*>(OGGETTO + 8) = 1; gira("altra versione del gioco: non scrive", [] { if (chiamate > 2000) { OK(originale() && addosso_ora && !tolte && !avvisi); throw Fine{}; } });
    prepara(); scheda_ferma = true; gira("scheda non scrivibile", [] { if (chiamate > 500) { OK(nel_log("non si puo' scrivere") && originale() && addosso_ora && !g_scheda); throw Fine{}; } });
    prepara(); rifiuta_togli = true; gira("il gioco non la toglie", [] { if (chiamate > 800) { OK(originale() && addosso_ora && !messe && g_passo == SPENTA); throw Fine{}; } });
    prepara(); rifiuta_metti = 2; gira("il gioco la rimette solo alla terza prova (successo su console)", [] { if (nel_log("polo dipinta")) { OK(addosso_ora && messe == 1 && nostra(grande, L2048)); throw Fine{}; } });
    prepara(); for (u32 l = 0; l < 6; l++) giacca(intero + LIVELLI[l].da, l); gira("la texture intera: dipinge tutti i livelli con la ricerca svelta", [] {
        if (nel_log("polo dipinta")) { for (u32 l = 0; l < 6; l++) OK(nostra(intero + LIVELLI[l].da, l)); OK(g_quanti == 6 && !nel_log("ricerca completa")); throw Fine{}; } });
    static u8 altro[DISEGNO]; memset(altro, 0x5a, DISEGNO); memcpy(altro, "POLONAP1", 8);
    prepara(); file_finto = altro, misura_file = DISEGNO; gira("con polo.bin usa il disegno del file", [] { if (nel_log("polo dipinta")) { OK(grande[0] == 0x5a && grande[2097151] == 0x5a && nel_log("uso il disegno di polo.bin")); throw Fine{}; } });
    prepara(); file_fuori = true, file_finto = altro, misura_file = DISEGNO; gira("polo.bin accanto al plugin: lo usa lo stesso", [] { if (nel_log("polo dipinta")) { OK(grande[0] == 0x5a); throw Fine{}; } }); file_fuori = false;
    prepara(); file_finto = altro, misura_file = DISEGNO - 1; gira("polo.bin di misura sbagliata: disegno incluso", [] { if (nel_log("polo dipinta")) { OK(nostra(grande, L2048) && nel_log("non va bene")); throw Fine{}; } });
    altro[0] = 0; prepara(); file_finto = altro, misura_file = DISEGNO; gira("polo.bin senza firma: disegno incluso", [] { if (nel_log("polo dipinta")) { OK(nostra(grande, L2048) && nel_log("non va bene")); throw Fine{}; } });
    printf(male ? "%d controlli falliti\n" : "tutto ok\n", male);
    return male != 0;
}
