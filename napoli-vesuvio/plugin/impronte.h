// Primi 8 byte e impronta (FNV-1a a 64 bit; da 512 in su solo di 8 byte ogni 1024) della giacca 8fa8e2faab6f1938 della 01.003.001: servono a riconoscerla in memoria. Niente byte del gioco.
#pragma once
struct Livello { u32 lato, da, misura; u64 impronta, testa; };
constexpr Livello LIVELLI[] = {
    {64, 0x2000, 2048, 0xef3e8ebf8df86a14, 0x0b022a38838ea492}, {128, 0x4000, 8192, 0x9a413b2733662293, 0xbfdbfbf88bcfb534}, {256, 0x8000, 32768, 0xfb7bdc06635df6b4, 0xfff7e64093f0c5b7},
    {512, 0x10000, 131072, 0xeecafb5f62130380, 0xd454180083cfc5f8}, {1024, 0x30000, 524288, 0x69cab47ecb3f46bb, 0x688000008bafc5b7}, {2048, 0xb0000, 2097152, 0x40937cd734fffebd, 0xffffab82bd97cdf8},
};
