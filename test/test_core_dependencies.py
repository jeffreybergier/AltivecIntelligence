"""SDK-free regressions for Core dependency downloads and incremental builds."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class CoreDependencies(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        shutil.copy2(ROOT / 'altivec_toolchains.mk', self.root)
        shutil.copytree(ROOT / 'libs', self.root / 'libs',
                        ignore=shutil.ignore_patterns('build*', 'tarballs', 'cocoa*'))

    def make(self, lib, *args, ok=True):
        result = subprocess.run(
            ['make', '--no-print-directory', '-f', 'Makefile-mac', *args],
            cwd=self.root / 'libs' / lib, text=True, stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT, env={**os.environ, 'PATH':
                                          f"{self.root}:{os.environ['PATH']}"})
        self.assertEqual(result.returncode == 0, ok, result.stdout)
        return result.stdout

    def test_cache_is_verified_before_use_and_after_download(self):
        # Fake the transport, not the digest or the cache.
        curl = self.root / 'curl'
        curl.write_text('#!/bin/sh\nwhile [ "$1" != -o ]; do shift; done\n'
                        'printf replacement > "$2"\n')
        curl.chmod(0o755)
        cache = self.root / 'libs/libcurl/tarballs'
        cache.mkdir()
        path = cache / 'curl-0.0.1.tar.gz'
        path.write_bytes(b'corrupt')
        args = ['tarballs/' + path.name, 'CURL_VER=0.0.1', 'SOURCE_DOWNLOAD_ATTEMPTS=1']
        self.make('libcurl', *args, ok=False)
        self.assertFalse(path.exists())
        self.assertEqual(list(cache.iterdir()), [])
        digest = hashlib.sha256(b'replacement').hexdigest()
        self.make('libcurl', *args, f'CURL_SHA256={digest}')
        self.assertEqual(path.read_bytes(), b'replacement')
        curl.write_text('#!/bin/sh\nexit 1\n')
        self.make('libcurl', *args, f'CURL_SHA256={digest}')

    def test_external_prefix_notices(self):
        prebuilt = self.root / 'custom/lib'
        prebuilt.mkdir(parents=True)
        output = self.root / 'libs/core/build-mac/lib/AltivecCore-Licenses.txt'
        args = ['core', str(output), f'CURL_DIR={prebuilt.parent}']
        # External prefixes from before the upgrade have no licenses.txt.
        self.make(*args)
        self.assertIn('cJSON', output.read_text())
        (prebuilt / 'licenses.txt').write_text('external notices')
        self.make(*args)
        self.assertIn('external notices', output.read_text())

    def test_existing_core_outputs_do_not_hide_replaced_inputs(self):
        for name, key in [('libcurl.a', 'CURL_DIR'), ('libsqlite3.a', 'SQLITE_DIR')]:
            with self.subTest(name=name):
                lib = self.root / 'libs/core/build-mac/lib' / name
                lib.parent.mkdir(parents=True, exist_ok=True)
                lib.write_text('stale')
                prebuilt = self.root / 'prebuilt'
                (prebuilt / 'lib').mkdir(parents=True, exist_ok=True)
                (prebuilt / 'include').mkdir(exist_ok=True)
                for other in ('libcurl.a', 'libcrypto.a', 'libssl.a', 'libz.a',
                              'cacert.pem', 'libsqlite3.a'):
                    (prebuilt / 'lib' / other).write_text('new')
                (prebuilt / 'include/sqlite3.h').touch()
                self.make('core', str(lib), f'{key}={prebuilt}')
                self.assertEqual(lib.read_text(), 'new')

    def test_static_mac_core_supplies_proxy_framework(self):
        plan = subprocess.check_output([
            'make', '-f', '-', '--no-print-directory', 'show'], cwd=ROOT, text=True,
            input='PRODUCTS = Demo\nALTIVEC_PLATFORM = macOS\nDemo_CORE = static\n'
                  'include make/libraries.mk\nshow:\n\t@echo $(Demo_LDFLAGS)\n')
        self.assertIn('-framework SystemConfiguration', plan)
        self.assertIn('-framework CoreFoundation', plan)
