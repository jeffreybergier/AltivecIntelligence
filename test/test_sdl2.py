"""Exercise SDL product selection without the SDKs or a network."""
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class SDL2Product(unittest.TestCase):
    def plan(self, platform, linkage='static'):
        return subprocess.run(
            ['make', '--no-print-directory', '-s', '-f', '-',
             'ALTIVEC_ROOT=/engine', f'ALTIVEC_PLATFORM={platform}'],
            cwd=ROOT, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            input=f'''PRODUCTS = Demo Plain
Demo_TYPE = app
Demo_SDL2 = {linkage}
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
                self.assertEqual(plain, 'plain:')

    def test_reject_nonstatic_and_host(self):
        for platform, linkage in [('linux', 'static'), ('macOS', 'dynamic'),
                                  ('iOS', 'static dynamic')]:
            with self.subTest(platform=platform, linkage=linkage):
                result = self.plan(platform, linkage)
                self.assertNotEqual(result.returncode, 0, result.stdout)
                self.assertIn('Demo_SDL2', result.stdout)
