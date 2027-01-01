"""Lettura a pezzi dalla PS5 via FTP (solo RETR e LIST, non scrive mai). Indirizzo nella variabile PS5_IP."""
import ftplib, os
PEDS = "/mnt/sandbox/%s_000/app0/data/ttdb/peds/" % os.getenv("PS5_TITLE", "PPSA01547")   # esiste solo a gioco aperto
def apri():
    f = ftplib.FTP(); f.connect(os.environ["PS5_IP"], int(os.getenv("PS5_FTP", "2121")), 10); f.login(); f.voidcmd("TYPE I"); return f
def leggi(path, da, n):
    f = apri(); c = f.transfercmd("RETR " + path, rest=da); out = bytearray()
    while len(out) < n:
        d = c.recv(min(1 << 18, n - len(out)))
        if not d: break
        out += d
    c.close(); f.close(); return bytes(out)
