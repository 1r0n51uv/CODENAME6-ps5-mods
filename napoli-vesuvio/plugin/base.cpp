// Le tre funzioni che il compilatore da' per scontate.
using u64 = unsigned long long;
extern "C" {
void* memcpy(void* to, const void* from, u64 n) { void* const r = to; asm volatile("rep movsb" : "+D"(to), "+S"(from), "+c"(n) :: "memory"); return r; }
void* memset(void* to, int v, u64 n) { void* const r = to; asm volatile("rep stosb" : "+D"(to), "+c"(n) : "a"(v) : "memory"); return r; }
int memcmp(const void* a, const void* b, u64 n) {
    const auto *p = static_cast<const unsigned char*>(a), *q = static_cast<const unsigned char*>(b);
    for (; n; n--, p++, q++) if (*p != *q) return *p - *q;
    return 0;
}
}
