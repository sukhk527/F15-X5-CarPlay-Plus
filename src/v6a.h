/* F15 MOST diagnostic sink. Serialize only logging, never wait on another writer.
   Rotate in the same directory. Keep one preceding segment across reconnects. */
#ifndef V6A_LIMIT
#define V6A_LIMIT (4U * 1024U * 1024U)
#endif
static volatile int v6busy;
static u32 v6bytes, v6seq, v6part, v6lost;
static char v6line[4096];
static void v6open(void) {
  const char *p = getenv("RGHOOK_LOG");
  if (!p) p = "/var/iap/rghook.log";
  if (logfd >= 0) r_close(logfd);
  if (!getenv("RGHOOK_LOG")) {
    int (*movefile)(const char *, const char *) = (int (*)(const char *, const char *))libc("rename");
    if (movefile) movefile(p, "/var/iap/rghook.log.prev");
  }
  logfd = r_open(p, 0x301, 0600);
  v6bytes = 0;
  v6part++;
}
static void log_text(const char *s) {
  if (__atomic_exchange_n(&v6busy, 1, __ATOMIC_ACQUIRE)) {
    __atomic_fetch_add(&v6lost, 1, __ATOMIC_RELAXED);
    return;
  }
  unsigned long n = strlen(s);
  if (logfd == -2 || v6bytes + n + 128 > V6A_LIMIT) v6open();
  if (logfd >= 0) {
    int k = snprintf(v6line, sizeof v6line,
      "V6E9 start=%u ms=%u part=%u seq=%u lost=%u %s%s",
      rg_start_ms, rg_now_ms()-rg_start_ms, v6part, ++v6seq,
      __atomic_load_n(&v6lost, __ATOMIC_RELAXED), s, n && s[n-1]=='\n' ? "" : "\n");
    if (k > 0 && (unsigned)k < sizeof v6line) {
      for (int off=0; off<k;) {
        long w = r_write(logfd, v6line+off, k-off);
        if (w<=0) { __atomic_fetch_add(&v6lost,1,__ATOMIC_RELAXED); break; }
        off += w;
        v6bytes += w;
      }
    } else __atomic_fetch_add(&v6lost,1,__ATOMIC_RELAXED);
  }
  __atomic_store_n(&v6busy, 0, __ATOMIC_RELEASE);
}
