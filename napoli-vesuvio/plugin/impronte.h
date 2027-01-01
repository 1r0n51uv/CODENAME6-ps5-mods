// Primi 8 byte e impronta (FNV-1a a 64 bit) della giacca 8fa8e2faab6f1938 della 01.003.001: servono a riconoscerla in memoria. Niente byte del gioco.
#pragma once
struct Livello { u32 lato, da, misura; u64 impronta, testa; };
constexpr Livello LIVELLI[] = {
    {64, 0x2000, 2048, 0xef3e8ebf8df86a14, 0x0b022a38838ea492}, {128, 0x4000, 8192, 0x9a413b2733662293, 0xbfdbfbf88bcfb534}, {256, 0x8000, 32768, 0xfb7bdc06635df6b4, 0xfff7e64093f0c5b7},
    {512, 0x10000, 131072, 0xc64e24e9b04a2055, 0xd454180083cfc5f8}, {1024, 0x30000, 524288, 0x755b8329ae33c78c, 0x688000008bafc5b7}, {2048, 0xb0000, 2097152, 0x152724d6f9ffbbd3, 0xffffab82bd97cdf8},
};
