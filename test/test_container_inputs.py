#!/usr/bin/env python3
"""Check the actual pre-SDK COPY boundary without compilers or SDK archives."""
from pathlib import Path
import fnmatch
import re
import shlex
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


def generated_directories(directory, names):
    return [name for name in names if (Path(directory) / name).is_dir()
            and any(fnmatch.fnmatch(name, pattern) for pattern in
                    ('build', 'build-*', 'Intermediates', 'tarballs', '__pycache__'))]


class ContainerInputs(unittest.TestCase):
    def test_build_only_services(self):
        template = (ROOT / 'templates/compose.yml').read_text()
        self.assertEqual(template, (ROOT / 'packages/altivec-app/templates/compose.yml').read_text())
        for config, services in (((ROOT / 'compose.yml').read_text(), ['altivec']),
                                 (template, ['altivec', 'altivec-sdk'])):
            block = config.split('services:\n', 1)[1].split('\nvolumes:', 1)[0]
            self.assertEqual(re.findall(r'^  ([\w-]+):', block, re.M), services)
            self.assertNotIn('altivec-chooser', config)
            self.assertNotIn('IS_SANDBOX', config)
            for volume in ('altivec-sdk-legacy', 'altivec-sdk-modern'):
                self.assertEqual(block.count(volume + ':/osxcross/'), len(services))

    def test_no_agent_or_browser_install_layers(self):
        recipe = (ROOT / 'Containerfile').read_text()
        for marker in ('--dangerously-allow-all-scripts', '@playwright/',
                       'PLAYWRIGHT_', 'node-pty', 'antigravity', 'npm-tool-smoke',
                       'CLAUDE.md', 'GEMINI.md'):
            self.assertNotIn(marker, recipe, marker)
        self.assertFalse((ROOT / 'bin/altivec-chooser').exists())

    def test_samples_can_load_from_builder_inputs(self):
        with tempfile.TemporaryDirectory() as temporary:
            stage = Path(temporary)
            for line in (ROOT / 'Containerfile').read_text().splitlines():
                if line.startswith('RUN --mount=type=bind,from=altivec_sdk,'):
                    break
                if not line.startswith('COPY '):
                    continue
                args = [arg for arg in shlex.split(line)[1:]
                        if not arg.startswith('--')]
                destination = args[-1]
                if not destination.startswith('/altivec/'):
                    continue
                target = stage / destination.lstrip('/')
                for source in args[:-1]:
                    path = ROOT / source
                    if path.is_dir():
                        shutil.copytree(path, target, dirs_exist_ok=True,
                                        ignore=generated_directories)
                    else:
                        output = target / path.name if destination.endswith('/') else target
                        output.parent.mkdir(parents=True, exist_ok=True)
                        shutil.copy2(path, output)
            else:
                self.fail('SDK-dependent build instruction not found')

            runtime = stage / 'altivec'
            self.assertTrue((runtime / 'LICENSE').is_file(),
                            'Library packaging requires LICENSE before the SDK build')
            self.assertTrue((runtime / 'libs/sdl2/phone/compat.patch').is_file())
            for app in ('SingleWindow', 'SingleScreen', 'CURLmac', 'CURLphone', 'SDLHello'):
                with self.subTest(app=app):
                    result = subprocess.run(
                        ['make', '--no-print-directory', '-C', str(runtime / 'apps' / app),
                         'print-config', f'ALTIVEC_ROOT={runtime}'],
                        text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
                    self.assertEqual(result.returncode, 0, result.stdout)
                    self.assertIn('packages=', result.stdout)


if __name__ == '__main__':
    unittest.main()
