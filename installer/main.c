/* Installatore: un ELF con dentro i file, che li copia nella cartella di VIModLoader (o in INSTALL_ROOT) e finisce.
 * Lo lancia Payload Manager. mod.h lo genera tools/installer.sh.
 *
 * Copyright (C) 2027 1r0n51uv
 * Questo file e' software libero: GNU GPL versione 3 o successiva, come ps5-payload-sdk a cui si collega.
 * <https://www.gnu.org/licenses/> */
#include <errno.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

typedef struct { const char *path; const unsigned char *data; size_t size; } ModFile;
#include "mod.h"   /* MOD_NAME, MOD_VERSION, MOD_DIR, mod_files[] */

#ifndef DATA
#define DATA "/data"
#endif

typedef struct { char unused[45]; char message[3075]; } Notification;
int sceKernelSendNotificationRequest(int device, Notification *n, size_t size, int blocking);

static void say(const char *fmt, ...) {
    Notification n;
    va_list args;
    memset(&n, 0, sizeof n);
    va_start(args, fmt); vsnprintf(n.message, sizeof n.message, fmt, args); va_end(args);
    puts(n.message);
    sceKernelSendNotificationRequest(0, &n, sizeof n, 0);
}

/* Dove sta gia' la mod: accesa o spenta dalla pagina di VIModLoader. Se non c'e', fra quelle accese. */
static const char *home(void) {
#ifdef INSTALL_ROOT   /* non e' una mod: la cartella e' fissa */
    return DATA INSTALL_ROOT;
#else
    static const char *const places[] = {DATA "/GTAVI-MODS", DATA "/GTAVI-MODS/mods",
                                         DATA "/GTAVI-MODS-apagados", DATA "/GTAVI-MODS-apagados/mods"};
    char path[512];
    struct stat st;
    for (size_t i = 0; i < sizeof places / sizeof *places; i++) {
        snprintf(path, sizeof path, "%s/" MOD_DIR, places[i]);
        if (!stat(path, &st) && S_ISDIR(st.st_mode)) return places[i];
    }
    return places[0];
#endif
}

static int make_folders(const char *file) {
    char path[512];
    snprintf(path, sizeof path, "%s", file);
    for (char *p = path + 1; (p = strchr(p, '/')); p++) {
        *p = 0;
        if (mkdir(path, 0777) && errno != EEXIST) {
            struct stat st;
            if (stat(path, &st)) return -1;
        }
        *p = '/';
    }
    return 0;
}

static int same(const char *path, const ModFile *f) {
    unsigned char block[4096];
    size_t done = 0, n;
    FILE *in = fopen(path, "rb");
    if (!in) return 0;
    while ((n = fread(block, 1, sizeof block, in)) > 0) {
        if (n > f->size - done || memcmp(block, f->data + done, n)) { fclose(in); return 0; }
        done += n;
    }
    int ok = !ferror(in) && done == f->size;
    fclose(in);
    return ok;
}

/* Prima accanto, poi al suo posto: se qualcosa va storto il file di prima resta intero. */
static int put(const char *path, const ModFile *f) {
    char fresh[600], old[600];
    const char *leaf = strrchr(path, '/') + 1;
    if (same(path, f)) return 0;
    if (make_folders(path)) return -1;
    snprintf(fresh, sizeof fresh, "%s.nuovo", path);
    FILE *out = fopen(fresh, "wb");
    if (!out) return -1;
    int bad = fwrite(f->data, 1, f->size, out) != f->size;
    bad |= fflush(out) || fsync(fileno(out));
    bad |= fclose(out) != 0;
    if (!bad && !strcmp(leaf, "config.lua")) {   /* puo' averlo modificato chi gioca */
        snprintf(old, sizeof old, "%s.bak", path);
        bad = rename(path, old) && errno != ENOENT;
    }
    if (bad || rename(fresh, path)) { int why = errno; unlink(fresh); errno = why; return -1; }
    return 0;
}

/* Fino a GPS HUD 0.5.0 gli script stavano in scripts/ invece che in mods/scripts/. Toglie la copia vecchia di un file nostro;
 * un config.lua cambiato a mano diventa config.lua.bak accanto a quello nuovo. */
static void drop_old(const char *root, const ModFile *f) {
    char old[512], kept[600];
    if (strncmp(f->path, "mods/scripts/", 13)) return;
    snprintf(old, sizeof old, "%s/" MOD_DIR "/%s", root, f->path + 5);
    if (!strcmp(strrchr(old, '/') + 1, "config.lua") && !access(old, F_OK) && !same(old, f)) {
        snprintf(kept, sizeof kept, "%s/" MOD_DIR "/%s.bak", root, f->path);
        rename(old, kept);
    } else unlink(old);
    for (char *p; (p = strrchr(old, '/')) && strlen(old) > strlen(root) + sizeof MOD_DIR + 1;) {
        *p = 0;
        if (rmdir(old)) break;   /* non vuota: c'e' altro dentro */
    }
}

int main(void) {
    const char *root = home();
    char path[512];
    for (size_t i = 0; i < sizeof mod_files / sizeof *mod_files; i++) {
        snprintf(path, sizeof path, "%s/" MOD_DIR "/%s", root, mod_files[i].path);
        if (put(path, &mod_files[i])) {
            say("%s %s: installazione non riuscita\n%s: %s", MOD_NAME, MOD_VERSION, mod_files[i].path, strerror(errno));
            return 1;
        }
    }
    for (size_t i = 0; i < sizeof mod_files / sizeof *mod_files; i++) drop_old(root, &mod_files[i]);
    say("%s %s installata.%s", MOD_NAME, MOD_VERSION, strstr(root, "apagados") ? "\nE' spenta: accendila da VIModLoader." : "");
    return 0;
}
