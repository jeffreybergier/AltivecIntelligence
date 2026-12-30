/* Link on every slice. Run from an empty scratch directory on a test device.
 * Optional arguments: a trusted CA bundle and an HTTPS URL. */
#include <AltivecCore/AltivecCore.h>
#include <openssl/rand.h>
#include <stdio.h>
#include <string.h>

/* The wrong generated OpenSSL configuration can compile but change the ABI. */
typedef char check_bn_word[sizeof(BN_ULONG) == sizeof(void *) ? 1 : -1];

int main(int argc, char **argv)
{
  unsigned char random[32];
  sqlite3 *db = NULL;
  CURL *curl;
  CURLcode result = CURLE_OK;
  const curl_version_info_data *info;
  char error[CURL_ERROR_SIZE] = {0};
  int ok;

  if (argc != 1 && (argc != 3 || strncmp(argv[2], "https://", 8) != 0)) return 5;
  if (curl_global_init(CURL_GLOBAL_DEFAULT) != CURLE_OK) return 1;
  info = curl_version_info(CURLVERSION_NOW);
  printf("curl %s, %s, SQLite %s, zlib %s\n", info->version,
         OpenSSL_version(OPENSSL_VERSION), sqlite3_libversion(), zlibVersion());
  fflush(stdout);
  ok = (info->version_num == LIBCURL_VERSION_NUM &&
        (info->features & CURL_VERSION_SSL) &&
        (info->features & CURL_VERSION_ASYNCHDNS) &&
        (info->features & CURL_VERSION_LIBZ) &&
        OpenSSL_version_num() == OPENSSL_VERSION_NUMBER &&
        RAND_bytes(random, sizeof(random)) == 1 &&
        strcmp(sqlite3_libversion(), SQLITE_VERSION) == 0 &&
        strcmp(zlibVersion(), ZLIB_VERSION) == 0);
  if (!ok) {
    curl_global_cleanup();
    return 2;
  }
  ok = sqlite3_open("probe.db", &db) == SQLITE_OK &&
       sqlite3_exec(db, "PRAGMA journal_mode=WAL; BEGIN;"
                        "CREATE TABLE IF NOT EXISTS t (x);"
                        "INSERT INTO t VALUES(1); COMMIT;",
                    NULL, NULL, NULL) == SQLITE_OK;
  if (sqlite3_close(db) != SQLITE_OK || !ok) {
    curl_global_cleanup();
    return 3;
  }
  curl = curl_easy_init();
  if (!curl) {
    curl_global_cleanup();
    return 4;
  }
  if (argc == 3) {
    curl_easy_setopt(curl, CURLOPT_URL, argv[2]);
    curl_easy_setopt(curl, CURLOPT_CAINFO, argv[1]);
    curl_easy_setopt(curl, CURLOPT_ERRORBUFFER, error);
    curl_easy_setopt(curl, CURLOPT_NOBODY, 1L);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT, 30L);
    result = curl_easy_perform(curl);
    if (result != CURLE_OK) fprintf(stderr, "curl: %s\n", error);
  }
  curl_easy_cleanup(curl);
  curl_global_cleanup();
  return (int)result;
}
