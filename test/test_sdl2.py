"""Exercise SDL product selection without the SDKs or a network."""
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class SDL2Product(unittest.TestCase):
    def plan(self, platform, linkage='static', gfx=''):
        return subprocess.run(
            ['make', '--no-print-directory', '-s', '-f', '-',
             'ALTIVEC_ROOT=/engine', f'ALTIVEC_PLATFORM={platform}'],
            cwd=ROOT, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            input=f'''PRODUCTS = Demo Plain
Demo_TYPE = app
Demo_SDL2 = {linkage}
Demo_SDL2_GFX = {gfx}
include make/libraries.mk
show:
\t@echo $(Demo_FLAGS) $(Demo_STATIC_LIBS) $(Demo_LDFLAGS) $(Demo_RESOURCES)
\t@echo plain: $(Plain_FLAGS) $(Plain_STATIC_LIBS) $(Plain_LDFLAGS) $(Plain_RESOURCES)
''')

    def test_standalone_static(self):
        for platform, target, framework in [('macOS', 'mac', 'OpenGL'),
                                             ('iOS', 'phone', 'OpenGLES')]:
            with self.subTest(platform=platform):
                result = self.plan(platform)
                self.assertEqual(result.returncode, 0, result.stdout)
                demo, plain = result.stdout.splitlines()
                root = f'/engine/libs/sdl2/build-{target}'
                self.assertIn(f'-I{root}/include', demo)
                self.assertIn(f'{root}/lib/libSDL2.a', demo)
                self.assertIn(f'{root}/lib/SDL2-LICENSE.txt', demo)
                self.assertIn(f'-framework {framework} ', demo)
                self.assertNotIn('AltivecCore', demo)
                self.assertNotIn('SDL2_gfx', demo)
                self.assertIn('-framework AudioToolbox ', demo)
                native = 'AudioUnit' if target == 'mac' else 'AVFoundation'
                self.assertIn(f'-framework {native} ', demo)
                self.assertEqual(plain, 'plain:')

    def test_gfx_is_optional_and_precedes_sdl(self):
        for platform in ('macOS', 'iOS'):
            result = self.plan(platform, gfx='static')
            self.assertEqual(result.returncode, 0, result.stdout)
            demo, plain = result.stdout.splitlines()
            self.assertIn('SDL2_gfx-LICENSE.txt', demo)
            self.assertLess(demo.index('libSDL2_gfx.a'), demo.index('libSDL2.a'))
            self.assertEqual(plain, 'plain:')

    def test_gfx_requires_static_sdl_and_gfx(self):
        for sdl, gfx in [('', 'static'), ('static', 'dynamic'), ('', 'static static')]:
            result = self.plan('macOS', sdl, gfx)
            self.assertNotEqual(result.returncode, 0, result.stdout)
            self.assertIn('Demo_SDL2_GFX', result.stdout)

    def test_reject_nonstatic_and_host(self):
        for platform, linkage in [('linux', 'static'), ('macOS', 'dynamic'),
                                  ('iOS', 'static dynamic')]:
            with self.subTest(platform=platform, linkage=linkage):
                result = self.plan(platform, linkage)
                self.assertNotEqual(result.returncode, 0, result.stdout)
                self.assertIn('Demo_SDL2', result.stdout)
