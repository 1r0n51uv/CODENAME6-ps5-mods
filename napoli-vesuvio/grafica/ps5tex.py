"""Texture BC1 della PS5 (blocchi standard da 64 KB) e pacchetti KRMPAK1."""
import struct, numpy as np
PAT = "xyyxxyxyxyxyx"; BW, BH = 128, 64                # blocco 64 KB = 128x64 elementi BC1 = 512x256 pixel
_a = np.arange(8192); BX = np.zeros(8192, int); BY = np.zeros(8192, int); _i = _j = 0
for _k, _c in enumerate(PAT):
    if _c == "x": BX |= ((_a >> _k) & 1) << _i; _i += 1
    else: BY |= ((_a >> _k) & 1) << _j; _j += 1
def zone(b):
    assert b[:8] == b"KRMPAK1\0"; n = struct.unpack_from("<I", b, 8)[0]
    return [struct.unpack_from("<4Q", b, 24 + 32 * i) for i in range(n)]
def srotola(d, w, h):
    """byte di un livello -> elementi [h/4, w/4] da 8 byte"""
    cw, ch = -(-w // 512), -(-h // 256); e = np.frombuffer(d, "<u8", cw * ch * 8192).reshape(ch, cw, 8192)
    o = np.zeros((ch * BH, cw * BW), "<u8")
    for r in range(ch):
        for c in range(cw): o[r * BH + BY, c * BW + BX] = e[r, c]
    return o[:h // 4, :w // 4]
def arrotola(o):
    h, w = o.shape; cw, ch = -(-w // BW), -(-h // BH); p = np.zeros((ch * BH, cw * BW), "<u8"); p[:h, :w] = o
    return b"".join(p[r * BH + BY, c * BW + BX].astype("<u8").tobytes() for r in range(ch) for c in range(cw))
def _rgb(v):
    r, g, b = v >> 11, v >> 5 & 63, v & 31
    return np.stack([r << 3 | r >> 2, g << 2 | g >> 4, b << 3 | b >> 2], -1).astype(np.int32)
def decodifica(o):
    h, w = o.shape; c0 = (o & 0xffff).astype(np.int32); c1 = (o >> np.uint64(16) & np.uint64(0xffff)).astype(np.int32); ix = (o >> np.uint64(32)).astype(np.uint32)
    a, b = _rgb(c0), _rgb(c1); q = (c0 > c1)[..., None]
    pal = np.stack([a, b, np.where(q, (2 * a + b) // 3, (a + b) // 2), np.where(q, (a + 2 * b) // 3, 0)], 2)
    i = np.stack([(ix >> np.uint32(2 * k)) & 3 for k in range(16)], -1).astype(int)
    return np.take_along_axis(pal, i[..., None], 2).reshape(h, w, 4, 4, 3).transpose(0, 2, 1, 3, 4).reshape(h * 4, w * 4, 3).astype(np.uint8)
def codifica(im):
    """RGB uint8 -> elementi BC1, sempre opachi (c0 > c1)"""
    H, W = im.shape[:2]; h, w = max(1, -(-H // 4)), max(1, -(-W // 4))
    im = np.pad(im, ((0, h * 4 - H), (0, w * 4 - W), (0, 0)), "edge")
    p = im.reshape(h, 4, w, 4, 3).transpose(0, 2, 1, 3, 4).reshape(-1, 16, 3).astype(np.float32); out = np.empty(h * w, "<u8")
    for s in range(0, len(p), 65536):
        q = p[s:s + 65536]; m = q.mean(1, keepdims=True); d = q - m; C = np.einsum("nij,nik->njk", d, d)
        v = d[np.arange(len(q)), np.abs(d).sum(-1).argmax(1)] + 1e-3
        for _ in range(6): v = np.einsum("njk,nk->nj", C, v) + v * 1e-3; v /= np.linalg.norm(v, axis=1, keepdims=True) + 1e-12
        t = np.einsum("nij,nj->ni", d, v); k = np.arange(len(q)); e0, e1 = q[k, t.argmax(1)], q[k, t.argmin(1)]
        f = lambda e: (np.rint(e[:, 0] / 255 * 31).astype(np.int64) << 11) | (np.rint(e[:, 1] / 255 * 63).astype(np.int64) << 5) | np.rint(e[:, 2] / 255 * 31).astype(np.int64)
        a, b = f(e0), f(e1); a, b = np.maximum(a, b), np.minimum(a, b)
        u = a == b; b = np.where(u & (b > 0), b - 1, b); a = np.where(u & (a == 0), 1, a)
        A, B = _rgb(a).astype(np.float32), _rgb(b).astype(np.float32); pal = np.stack([A, B, (2 * A + B) / 3, (A + 2 * B) / 3], 1)
        ix = ((q[:, :, None] - pal[:, None]) ** 2).sum(-1).argmin(-1).astype(np.uint64)
        bits = (ix << (2 * np.arange(16, dtype=np.uint64))).sum(1).astype(np.uint64)
        out[s:s + 65536] = a.astype(np.uint64) | b.astype(np.uint64) << np.uint64(16) | bits << np.uint64(32)
    return out.reshape(h, w)
