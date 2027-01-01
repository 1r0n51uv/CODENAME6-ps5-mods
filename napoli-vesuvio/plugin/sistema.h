// Cio' che serve di Windows e di ViceHook (sdk/inc/main.h, MIT), dichiarato a mano: qui non c'e' l'SDK di Windows.
#pragma once
using u8 = unsigned char; using u16 = unsigned short; using u32 = unsigned int; using u64 = unsigned long long;
static_assert(sizeof(void*) == 8 && sizeof(u64) == 8, "solo 64 bit");
#ifdef PROVA
#define DA_FUORI extern "C"
#else
#define DA_FUORI extern "C" __declspec(dllimport)
#endif
using HMODULE = void*;
struct Ped { u64 a, b; };
struct Capo { u32 nome, categoria; u8 chiave[12]; u32 ha_chiave; };                     // VhWornKey
struct Regione { u64 base, allocata; u32 permessi_prima, parte; u64 misura; u32 stato, permessi, tipo, vuoto; };   // MEMORY_BASIC_INFORMATION
static_assert(sizeof(Capo) == 24 && sizeof(Regione) == 48, "misure");
DA_FUORI void scriptRegister(HMODULE, void (*)());
DA_FUORI void scriptUnregister(HMODULE);
DA_FUORI void scriptWait(unsigned long);
DA_FUORI void nativeInit(u64);
DA_FUORI u64* nativeCall();
using Tasto = void(u32, u16, u8, int, int, int, int);
DA_FUORI void keyboardHandlerRegister(Tasto*);
DA_FUORI void keyboardHandlerUnregister(Tasto*);
DA_FUORI void showNotification(const char*);
DA_FUORI void logLine(const char*);
DA_FUORI int memRead(const void*, void*, u64);
DA_FUORI int memWrite(void*, const void*, u64);
DA_FUORI int pedWornKeys(Ped, Capo*, int);
DA_FUORI int pedWornRemove(Ped, u32);
DA_FUORI int pedWornEquip(Ped, const u8*);
DA_FUORI u64 VirtualQuery(const void*, Regione*, u64);
DA_FUORI unsigned long GetTickCount();
DA_FUORI int QueryPerformanceCounter(long long*);
DA_FUORI u32 GetModuleFileNameW(HMODULE, char16_t*, u32);
DA_FUORI void* CreateFileW(const char16_t*, u32, u32, void*, u32, u32, void*);
DA_FUORI int GetFileSizeEx(void*, long long*);
DA_FUORI int ReadFile(void*, void*, u32, u32*, void*);
DA_FUORI int CloseHandle(void*);
extern "C" void* memcpy(void*, const void*, u64);
extern "C" void* memset(void*, int, u64);
extern "C" int memcmp(const void*, const void*, u64);
extern "C" const u8 g_polo[];                                                           // polo.bin, messo dentro da compila.sh
#define ENTRATA extern "C" int DllMain
