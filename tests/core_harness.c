#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include "wasm3.h"

// M0 Gate 1: muat kuro_core.wasm, periksa ABI, jalankan 1000 kejadian sintetis, cetak sidik golden.
int main(int argc, char **argv) {
    const char *path = argc > 1 ? argv[1] : "host/Resources/kuro_core.wasm";
    FILE *f = fopen(path, "rb");
    if (!f) { perror("buka modul"); return 1; }
    fseek(f, 0, SEEK_END);
    long size = ftell(f);
    fseek(f, 0, SEEK_SET);
    uint8_t *bytes = malloc((size_t)size);
    if (!bytes || fread(bytes, 1, (size_t)size, f) != (size_t)size) { printf("baca gagal\n"); return 1; }
    fclose(f);

    IM3Environment env = m3_NewEnvironment();
    IM3Runtime rt = m3_NewRuntime(env, 64 * 1024, NULL);
    IM3Module mod = NULL;
    M3Result r = m3_ParseModule(env, &mod, bytes, (uint32_t)size);
    if (r) { printf("parse gagal: %s\n", r); return 2; }
    r = m3_LoadModule(rt, mod);
    if (r) { printf("load gagal (modul butuh impor?): %s\n", r); return 3; }

    IM3Function fver = NULL, fdigest = NULL, fdecide = NULL;
    if ((r = m3_FindFunction(&fver, rt, "kuro_schema_version"))) { printf("ekspor kuro_schema_version tidak ada: %s\n", r); return 4; }
    if ((r = m3_CallV(fver))) { printf("panggil schema_version: %s\n", r); return 4; }
    uint32_t ver = 0;
    if ((r = m3_GetResultsV(fver, &ver))) { printf("hasil schema_version: %s\n", r); return 4; }
    printf("kuro_schema_version = %u\n", ver);
    if (ver != 1) { printf("versi skema tidak dikenal\n"); return 5; }

    if ((r = m3_FindFunction(&fdigest, rt, "kuro_digest"))) { printf("ekspor kuro_digest tidak ada: %s\n", r); return 6; }
    if ((r = m3_FindFunction(&fdecide, rt, "kuro_decide"))) { printf("ekspor kuro_decide tidak ada: %s\n", r); return 6; }

    uint32_t memsize = 0;
    uint8_t *mem = m3_GetMemory(rt, &memsize, 0);
    if (!mem || memsize < 4096) { printf("memori linear tidak tersedia\n"); return 7; }
    printf("memori linear: %u byte\n", memsize);

    const uint32_t REQ_AT = 1024, OUT_AT = 4096, OUT_CAP = 2048;
    uint64_t acc = 14695981039346656037ULL;

    for (int i = 0; i < 1000; i++) {
        char req[200];
        int n = snprintf(req, sizeof req,
            "{\"schema_version\":1,\"request_id\":\"%04d\",\"kind\":\"policy_check\",\"payload\":{\"app\":\"com.apple.TextEdit\",\"excluded\":%s}}",
            i, (i % 7 == 0) ? "true" : "false");
        if (n <= 0 || (uint32_t)n > REQ_AT) { printf("permintaan terlalu besar\n"); return 8; }
        memcpy(mem + REQ_AT, req, (size_t)n);

        if ((r = m3_CallV(fdigest, (uint32_t)REQ_AT, (uint32_t)n))) { printf("panggil digest: %s\n", r); return 9; }
        uint64_t digest = 0;
        if ((r = m3_GetResultsV(fdigest, &digest))) { printf("hasil digest: %s\n", r); return 9; }

        memset(mem + OUT_AT, 0, OUT_CAP);
        if ((r = m3_CallV(fdecide, (uint32_t)REQ_AT, (uint32_t)n, (uint32_t)OUT_AT, (uint32_t)OUT_CAP))) { printf("panggil decide: %s\n", r); return 9; }
        uint64_t outlen = 0;
        if ((r = m3_GetResultsV(fdecide, &outlen))) { printf("hasil decide: %s\n", r); return 9; }
        if (outlen == 0 || outlen > OUT_CAP) { printf("panjang balasan janggal: %llu\n", (unsigned long long)outlen); return 10; }

        acc ^= digest;
        acc *= 1099511628211ULL;
        for (uint64_t k = 0; k < outlen; k++) { acc ^= mem[OUT_AT + k]; acc *= 1099511628211ULL; }
        if (i == 0) printf("contoh balasan[0]: %.*s\n", (int)outlen, (char *)(mem + OUT_AT));
    }

    printf("gate1_golden=%016llx kasus=1000\n", (unsigned long long)acc);
    return 0;
}
