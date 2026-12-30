/* OpenSSL's generated ABI settings belong to the selected Mach-O slice. */
#if defined(__ppc__) || defined(__POWERPC__)
# include "configuration-ppc.h"
#elif defined(__i386__)
# include "configuration-i386.h"
#elif defined(__x86_64__)
# include "configuration-x86_64.h"
#elif defined(__arm64__) || defined(__aarch64__)
# include "configuration-arm64.h"
#else
# error Unsupported AltivecCore Mac architecture
#endif
