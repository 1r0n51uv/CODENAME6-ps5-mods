// Impronte (FNV-1a a 64 bit) della giacca 8fa8e2faab6f1938 della 01.003.001: servono a riconoscerla in memoria. Niente byte del gioco.
#pragma once
struct Livello { u32 lato, da, misura; u64 impronta; };
constexpr Livello LIVELLI[] = {
    {64, 0x2000, 2048, 0xef3e8ebf8df86a14}, {128, 0x4000, 8192, 0x9a413b2733662293}, {256, 0x8000, 32768, 0xfb7bdc06635df6b4},
    {512, 0x10000, 131072, 0xc64e24e9b04a2055}, {1024, 0x30000, 524288, 0x755b8329ae33c78c}, {2048, 0xb0000, 2097152, 0x152724d6f9ffbbd3},
};
// Pagine da riconoscere: posto nella texture, primi 8 byte, impronta della pagina (0: si controlla subito tutto il livello).
struct Ancora { u32 livello, da; u64 testa, impronta; };
constexpr Ancora ANCORE[] = {
    {0, 0x2000, 0x0b022a38838ea492, 0}, {1, 0x4000, 0xbfdbfbf88bcfb534, 0}, {2, 0x8000, 0xfff7e64093f0c5b7, 0},
    {3, 0x10000, 0xd454180083cfc5f8, 0xc2c866270da1e609}, {3, 0x26000, 0x020badb56acb7b2c, 0xff88ec3b093f3643},
    {4, 0x30000, 0x688000008bafc5b7, 0xfed82634ceab372d}, {4, 0x5b000, 0x2f3fbff752085a49, 0x2d80adddadb996ed},
    {5, 0xb0000, 0xffffab82bd97cdf8, 0x915dd7b3084ffec4}, {5, 0x15b000, 0x55ffaa028c109c92, 0x22f2a8bd7fa2eb91},
};
