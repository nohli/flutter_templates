"""Build once and drive the Android tablet screenshot selection in isolation."""
import io
import json
import os
from pathlib import Path
import re
import shutil
import signal
import socket
import subprocess
import tarfile
import tempfile
import time
import uuid
import xml.etree.ElementTree as ET

from quick_tour import APP, SOURCE, TARGET, output, run, stop_process, verify_images

IMAGE = 'system-images;android-36.1;google_apis_playstore;arm64-v8a'
MODEL = 'pixel_tablet'
BINARY = 'build/app/outputs/flutter-apk/app-debug.apk'
RESPONSE = 'build/integration_response_data.json'


def check_disk(root, state):
    free = shutil.disk_usage(root).free
    state['minimum_free_bytes'] = min(free, state.get('minimum_free_bytes', free))
    if free < 13_000_000_000:
        raise RuntimeError(f'Android tablet tour stopped to protect the 12 GB floor: {free} bytes free')


def wait_process(command, log_file, src, env, root, state, timeout):
    with log_file.open('a') as log:
        proc = subprocess.Popen(command, cwd=src, env=env, stdout=log, stderr=subprocess.STDOUT,
                                start_new_session=True)
        deadline = time.monotonic() + timeout
        try:
            while proc.poll() is None:
                check_disk(root, state)
                if time.monotonic() >= deadline:
                    raise TimeoutError(f'Command exceeded its deadline. See {log_file}')
                time.sleep(0.5)
            if proc.returncode:
                raise subprocess.CalledProcessError(proc.returncode, command)
        finally:
            stop_process(proc)


def build_apk(src, root, env, state, log):
    src.mkdir()
    revision = state['source_revision']
    files = ['lib', 'assets', 'shaders', 'android', 'integration_test', 'test_driver',
             '.fvmrc', 'pubspec.yaml', 'pubspec.lock', 'l10n.yaml', 'analysis_options.yaml']
    archive = subprocess.check_output(['git', '-C', SOURCE, 'archive', revision, '--', *files])
    with tarfile.open(fileobj=io.BytesIO(archive)) as entries:
        entries.extractall(src, filter='data')
    for relative in ('gradlew', 'gradle/wrapper/gradle-wrapper.jar'):
        shutil.copy2(SOURCE / 'android' / relative, src / 'android' / relative)
    with (src / 'android/gradle.properties').open('a') as settings:
        settings.write('\norg.gradle.workers.max=2\n')
    wait_process(['fvm', 'flutter', 'pub', 'get', '--offline'], log, src, env, root, state, 120)
    start = time.monotonic()
    defines = SOURCE / '.env'
    command = ['fvm', 'flutter', 'build', 'apk', '--target-platform', 'android-arm64',
               '--debug', '--no-pub', '-t', TARGET]
    if defines.is_file():
        command.append(f'--dart-define-from-file={defines}')
    wait_process(command, log, src, env, root, state, 900)
    state['build_s'] = round(time.monotonic() - start, 2)


def capture_share(adb, dest, pending):
    top = output(*adb, 'shell', 'dumpsys', 'activity', 'activities', timeout=10)
    if not re.search(r'(?:topResumedActivity|mResumedActivity).*ChooserActivity', top):
        return False
    dump = '/data/local/tmp/templates-share-picker.xml'
    run(*adb, 'shell', 'uiautomator', 'dump', dump, stdout=subprocess.DEVNULL, timeout=15)
    tree = ET.fromstring(output(*adb, 'shell', 'cat', dump, timeout=10))
    if not any('chooser' in node.get('resource-id', '').lower() or
               'intentresolver' in node.get('package', '') for node in tree.iter('node')):
        return False
    with (dest / 'native-share-sheet.png').open('wb') as image:
        run(*adb, 'exec-out', 'screencap', '-p', stdout=image, timeout=20)
    run(*adb, 'shell', 'input', 'keyevent', 'BACK', timeout=10)
    run(*adb, 'shell', 'run-as', APP, 'touch', Path(pending).parent / 'share-captured', timeout=10)
    return True


def export_pass(adb, dest, result):
    folder = output(*adb, 'shell', 'run-as', APP, 'find', 'cache', 'code_cache',
                    '-type', 'd', '-name', 'quick-tour', timeout=15)
    if not folder:
        return
    if folder not in ('cache/quick-tour', 'code_cache/quick-tour'):
        raise ValueError(f'Unexpected capture directory: {folder}')
    for name in output(*adb, 'shell', 'run-as', APP, 'ls', folder, timeout=15).splitlines():
        if re.fullmatch(r'pending-[a-zA-Z]+\.txt', name):
            result['failed_screens'].append(output(*adb, 'exec-out', 'run-as', APP,
                                                   'cat', f'{folder}/{name}', timeout=15))
        elif re.fullmatch(r'[a-z0-9-]+\.png', name):
            with (dest / name).open('wb') as stream:
                run(*adb, 'exec-out', 'run-as', APP, 'cat', f'{folder}/{name}', stdout=stream, timeout=20)
        elif name != 'share-captured':
            raise ValueError(f'Unexpected capture file: {name}')
    verify_images(dest, result)


def pass_on_device(src, dest, root, adb, env, state, result, screens=None):
    dest.mkdir(exist_ok=True)
    result.update(captures=[], failed_screens=[])
    response_path = src / RESPONSE
    response_path.unlink(missing_ok=True)
    command = ['fvm', 'flutter', 'drive', '--no-pub', '--keep-app-running',
               '--driver=test_driver/quick_tour_tablet.dart', '--target=' + TARGET,
               '--use-application-binary=' + BINARY, '-d', adb[-1]]
    env = {**env, 'TEMPLATES_TOUR_ADB': adb[0], 'TEMPLATES_TOUR_TABLET': adb[-1],
           'TEMPLATES_TOUR_SCREENS': json.dumps(screens)}
    share_saved = screens is not None
    with (dest / 'runner.log').open('w') as log:
        proc = subprocess.Popen(command, cwd=src, env=env, stdout=log, stderr=subprocess.STDOUT,
                                start_new_session=True)
        deadline = time.monotonic() + 600
        try:
            while proc.poll() is None:
                check_disk(root, state)
                if time.monotonic() >= deadline:
                    raise TimeoutError(f'Android tablet drive exceeded its deadline. See {log.name}')
                if not share_saved:
                    pending = subprocess.run([*adb, 'shell', 'run-as', APP, 'find', 'cache', 'code_cache',
                                              '-name', 'pending-share.txt'], capture_output=True, text=True,
                                             timeout=10)
                    if pending.returncode == 0 and pending.stdout.strip():
                        share_saved = capture_share(adb, dest, pending.stdout.strip())
                time.sleep(0.6)
            result['driver_exit'] = proc.returncode
        finally:
            stop_process(proc)
            if response_path.is_file():
                shutil.copy2(response_path, dest / 'response.json')
            start = time.monotonic()
            export_pass(adb, dest, result)
            result['export_s'] = round(time.monotonic() - start, 2)
    if result['driver_exit']:
        raise RuntimeError(f'Android tablet driver failed. See {dest / "runner.log"}')
    response = json.loads(response_path.read_text())
    cases = response['cases']
    expected = 12 if screens is None else 10
    result.update(cases=cases, navigation_s=response['navigation_ms'] / 1000,
                  capture_s=response['capture_ms'] / 1000)
    if len(cases) != expected or not all(value is True for value in cases.values()):
        raise RuntimeError(f'Expected {expected} passing Android tablet cases, received {cases}')
    if (response['tablet_selection'] != screens or result['failed_screens'] or
            sorted(result['captures']) != sorted(response['screens']) or
            (sorted(result['captures']) != screens if screens is not None else len(result['captures']) != 68)):
        raise RuntimeError(f'Android tablet screenshot selection did not match. See {dest}')
    print(f'Android tablet: {len(result["captures"])} captures, {result["navigation_s"]:.1f}s navigation.',
          flush=True)


def run_tablet(dest, screens=None):
    dest.mkdir(parents=True, exist_ok=True)
    if any(dest.iterdir()):
        raise ValueError(f'Choose an empty output directory: {dest}')
    start = time.monotonic()
    root = Path(tempfile.mkdtemp(prefix='templates-tablet-', dir='/private/tmp'))
    src = root / 'app'
    device_set = root / 'avds'
    name = f'UI Templates Android tablet tour {uuid.uuid4().hex[:7]}'
    avd = name.replace(' ', '_')
    sdk = Path(os.environ.get('ANDROID_HOME', Path.home() / 'Library/Android/sdk'))
    adb = [str(sdk / 'platform-tools/adb')]
    env = {**os.environ, 'ANDROID_AVD_HOME': str(device_set)}
    env.setdefault('JAVA_HOME', '/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home')
    manager = sdk / 'cmdline-tools/latest/bin/avdmanager'
    state = dict(platform='android-tablet', name=name, avd=avd, runtime=IMAGE, model=MODEL, scratch=str(root),
                 build_root=str(src), device_set=str(device_set), screen='setup',
                 source_revision=output('git', '-C', SOURCE, 'rev-parse', 'HEAD'))

    def save():
        (dest / 'summary.json').write_text(json.dumps(state, indent=2) + '\n')

    def crash_buffer():
        return output(*adb, 'logcat', '-b', 'crash', '-d', '-v', 'epoch', timeout=10)

    save()
    emulator = None
    device = None
    baseline = None
    try:
        check_disk(root, state)
        build_apk(src, root, env, state, dest / 'build.log')
        apk = src / BINARY
        state['apk_sha256'] = output('shasum', '-a', '256', apk).split()[0]
        device_set.mkdir()
        run(manager, 'create', 'avd', '-n', avd, '-k', IMAGE, '-d', MODEL, input=b'no\n', env=env, timeout=60)
        with (device_set / f'{avd}.avd' / 'config.ini').open('a') as ini:
            ini.write(f'\navd.ini.displayname={name}\n')
        save()
        boot_start = time.monotonic()
        with socket.socket() as server, (dest / 'emulator.log').open('w') as log:
            server.bind(('127.0.0.1', 0))
            server.listen()
            server.settimeout(60)
            emulator = subprocess.Popen(
                [sdk / 'emulator/emulator', '-avd', avd, '-no-window', '-no-audio',
                 '-no-snapshot', '-cores', '2', '-feature', '-WiFiPacketStream',
                 '-report-console', f'tcp:{server.getsockname()[1]}'],
                env=env, stdout=log, stderr=subprocess.STDOUT, start_new_session=True,
            )
            conn, _ = server.accept()
            with conn:
                device = f'emulator-{int(conn.recv(32))}'
        state['device'] = device
        save()
        adb += ['-s', device]
        deadline = time.monotonic() + 180
        while time.monotonic() < deadline:
            check_disk(root, state)
            if emulator.poll() is not None:
                raise RuntimeError(f'Android emulator exited during boot ({emulator.returncode})')
            boot = subprocess.run([*adb, 'shell', 'getprop', 'sys.boot_completed'], capture_output=True,
                                  text=True, timeout=10)
            if boot.returncode == 0 and boot.stdout.strip() == '1':
                break
            time.sleep(1)
        else:
            raise TimeoutError('Android tablet boot did not complete')
        state['guest'] = {key: output(*adb, 'shell', 'getprop', prop, timeout=10) for key, prop in (
            ('release', 'ro.build.version.release'), ('api', 'ro.build.version.sdk'),
            ('abi', 'ro.product.cpu.abi'), ('build', 'ro.build.id'), ('locale', 'ro.product.locale'))}
        state['guest'].update(size=output(*adb, 'shell', 'wm', 'size', timeout=10),
                              density=output(*adb, 'shell', 'wm', 'density', timeout=10),
                              appearance=output(*adb, 'shell', 'cmd', 'uimode', 'night', timeout=10),
                              text_scale=output(*adb, 'shell', 'settings', 'get', 'system', 'font_scale',
                                                timeout=10))
        baseline = crash_buffer()
        state['boot_s'] = round(time.monotonic() - boot_start, 2)
        state['screen'] = 'install'
        save()
        if screens:
            state['screen'] = 'focused'
            state['focused'] = {}
            save()
            pass_on_device(src, dest / 'focused', root, adb, env, state, state['focused'], screens)
            save()
            run(*adb, 'shell', 'pm', 'clear', APP, timeout=20)
        state['screen'] = 'full'
        save()
        pass_on_device(src, dest, root, adb, env, state, state)
        state['screen'] = 'complete'
    finally:
        try:
            if baseline is not None:
                try:
                    current = crash_buffer()
                except (OSError, subprocess.SubprocessError) as error:
                    state['crash_check_error'] = str(error)
                else:
                    previous = set(baseline.splitlines())
                    new_lines = [line for line in current.splitlines() if line not in previous]
                    state['crashes'] = new_lines if any(APP in line for line in new_lines) else []
                    state['guest_crash_lines'] = new_lines
            if device_set.exists():
                state['device_kib'] = int(output('du', '-sk', device_set).split()[0])
            state['free_before_device_cleanup'] = shutil.disk_usage(root).free
            if emulator:
                stop_process(emulator)
                state['emulator_exit'] = emulator.returncode
            if device_set.exists():
                shutil.rmtree(device_set)
            state['free_after_device_cleanup'] = shutil.disk_usage(root).free
            deadline = time.monotonic() + 20
            while device and device in output(adb[0], 'devices', timeout=10):
                identity = subprocess.run([*adb, 'emu', 'avd', 'name'], capture_output=True, text=True, timeout=5)
                if identity.returncode == 0 and avd not in identity.stdout.splitlines():
                    break
                if time.monotonic() >= deadline:
                    raise RuntimeError(f'Android tablet cleanup unverified: {device} ({avd})')
                time.sleep(0.5)
            state['device_removed'] = not device_set.exists()
        finally:
            state['scratch_kib'] = int(output('du', '-sk', root).split()[0])
            state['free_before_workspace_cleanup'] = shutil.disk_usage(root).free
            shutil.rmtree(root)
            state['free_after_workspace_cleanup'] = shutil.disk_usage(dest).free
            state['workspace_removed'] = not root.exists()
            state['total_s'] = round(time.monotonic() - start, 2)
            save()
    if state.get('crashes') or state.get('crash_check_error') or baseline is None:
        raise RuntimeError('Android tablet app crashed or the crash check could not finish')
