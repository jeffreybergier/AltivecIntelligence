/* OpenSSL's generated ABI settings belong to the selected Mach-O slice. */
#if defined(__arm__)
# include "configuration-armv7.h"
#elif defined(__arm64__) || defined(__aarch64__)
# include "configuration-arm64.h"
#else
# error Unsupported AltivecCore iOS architecture
#endif
