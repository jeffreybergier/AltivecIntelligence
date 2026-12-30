#!/usr/bin/env bash
# One isolated Apple prefix. Never let configure find Linux libraries via pkg-config.
set -euo pipefail
platform=$1 arch=$2
root=$PWD/build-$platform
prefix=$root/prefix/$arch
work=$root/intermediate/$arch
export PKG_CONFIG_LIBDIR=$prefix/lib/pkgconfig
# The engine's make overrides and jobserver do not belong to upstream builds.
unset PKG_CONFIG_PATH MAKEFLAGS MFLAGS MAKEOVERRIDES
opt=-O3
ssl_flags=()
ssl_cflags=
zflags=
libs='-lssl -lcrypto -lz -lpthread -ldl'
case "$platform/$arch" in
  mac/ppc|mac/i386)
    export MACOSX_DEPLOYMENT_TARGET=10.4
    # Tiger has realpath but crashes on realpath(path, NULL), which curl
    # uses for relative certificate paths in its TLS session cache.
    export ac_cv_func_realpath=no
    host=i386-apple-darwin
    if [[ $arch == ppc ]]; then host=powerpc-apple-darwin; fi
    target=darwin-$arch-cc
    opt+=' -std=gnu99'
    ssl_flags+=(no-asm)
    ;;
  mac/x86_64) host=x86_64-apple-darwin; target=darwin64-x86_64-cc ;;
  mac/arm64) host=aarch64-apple-darwin; target=darwin64-arm64-cc ;;
  phone/armv7)
    host=arm-apple-darwin; target=ios-cross
    # Mach-O cannot resolve the generated ARM assembly's armcap subtraction.
    # Use OpenSSL's locking fallback for 4-byte-aligned 64-bit atomics.
    ssl_flags+=(no-asm)
    ssl_cflags='-mfpu=neon -DBROKEN_CLANG_ATOMICS'
    ;;
  phone/arm64) host=aarch64-apple-darwin; target=ios64-cross ;;
  *) echo "Unknown slice: $platform/$arch" >&2; exit 1 ;;
esac
if [[ $platform == phone ]]; then libs+=' -lresolv'; fi
if [[ $arch != ppc && $arch != i386 ]]; then
  # Stop zlib 1.2.13's fdopen macro expanding inside Apple SDK headers.
  zflags='-Dfdopen=fdopen -Wno-deprecated-non-prototype -Wno-macro-redefined'
fi

rm -rf "$work" "$prefix"
mkdir -p "$work"/{zlib,openssl,curl} "$prefix"/{lib,include}
tar -xf "$3" -C "$work/zlib" --strip-components=1
tar -xf "$4" -C "$work/openssl" --strip-components=1
tar -xf "$5" -C "$work/curl" --strip-components=1

cd "$work/zlib"
CFLAGS="$CFLAGS $opt $zflags" ./configure --static --prefix="$prefix"
make -j"$JOBS" ARFLAGS=rc libz.a
cp libz.a "$prefix/lib/"
cp zlib.h zconf.h "$prefix/include/"

cd "$work/openssl"
CFLAGS="$CFLAGS $opt $ssl_cflags" ./Configure "$target" no-shared no-tests no-zlib \
  no-apps no-module no-dso --prefix="$prefix" --libdir=lib "${ssl_flags[@]}"
make -j"$JOBS" build_libs
make install_dev

cd "$work/curl"
curl_cc="$CC $CFLAGS"
CC="$curl_cc" CFLAGS="$opt" CPPFLAGS="-I$prefix/include" \
  LDFLAGS="-L$prefix/lib" LIBS="$libs" curl_cv_getaddrinfo_threadsafe=yes \
  ./configure --host="$host" --prefix="$prefix" --disable-shared --enable-static \
    --with-openssl="$prefix" --with-zlib="$prefix" --enable-threaded-resolver \
    --disable-alt-svc --disable-hsts --disable-ldap --disable-ldaps \
    --disable-symbol-hiding --disable-docs --disable-openssl-auto-load-config \
    --without-ca-bundle --without-ca-path --without-libpsl --without-nghttp2 \
    --without-brotli --without-zstd --without-libidn2 --without-libssh2
if [[ $arch == x86_64 ]]; then
  # Ubuntu Clang recognizes the builtin, but lacks the Darwin runtime helper
  # for checks newer than Mavericks. Keep curl's pre-10.12 timer fallback.
  sed -i 's/^#define HAVE_BUILTIN_AVAILABLE 1$/\/\* #undef HAVE_BUILTIN_AVAILABLE *\//' lib/curl_config.h
  grep -q '^/\* #undef HAVE_BUILTIN_AVAILABLE \*/' lib/curl_config.h
fi
if [[ $arch == ppc || $arch == i386 ]]; then
  grep -q '^/\* #undef HAVE_REALPATH \*/' lib/curl_config.h
fi
for feature in HAVE_GETADDRINFO_THREADSAFE USE_OPENSSL; do
  grep -q "^#define $feature 1" lib/curl_config.h || {
    echo " [!] $platform/$arch: curl missing $feature" >&2; exit 1
  }
done
make -j"$JOBS" -C lib install
make -C include install
