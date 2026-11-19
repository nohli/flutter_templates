#!/usr/bin/env python3
"""Run one UI Templates tour on a new headless mobile device."""
import argparse
import hashlib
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

APP = 'com.achimsapps.templates'
SOURCE = Path(__file__).resolve().parents[1]
TARGET = 'integration_test/quick_tour_test.dart'
SIM = ['xcrun', 'simctl']
REPORTS = Path.home() / 'Library/Logs/DiagnosticReports'
APPLE_RUNTIME = 'com.apple.CoreSimulator.SimRuntime.iOS-27-2'


def run(*args, timeout=180, **kwargs):
    return subprocess.run(args, check=True, timeout=timeout, **kwargs)


def output(*args, **kwargs):
    return run(*args, stdout=subprocess.PIPE, text=True, **kwargs).stdout.strip()


def prepare_project(src, apple, apple_revision=None):
    if apple_revision:
        # Exclude edits and generated files from concurrent device tours
        archive = subprocess.check_output(['git', '-C', SOURCE, 'archive', apple_revision, '--',
                                           'lib', 'assets', 'shaders', 'ios', 'integration_test', 'test_driver',
                                           '.fvmrc', 'pubspec.yaml', 'pubspec.lock', 'l10n.yaml', 'analysis_options.yaml'])
        with tarfile.open(fileobj=io.BytesIO(archive)) as source:
            source.extractall(src, filter='data')
        run('fvm', 'flutter', 'pub', 'get', '--offline', cwd=src)
        return

    files = subprocess.check_output(['git', '-C', SOURCE, 'ls-files', '-co', '--exclude-standard', '-z'])
    for raw in files.split(b'\0'):
        if not raw:
            continue
        path = Path(os.fsdecode(raw))
        if path.parts[0] not in {
            'lib', 'assets', 'shaders', 'android', 'ios', 'integration_test', 'test_driver',
            '.fvmrc', 'pubspec.yaml', 'pubspec.lock', 'l10n.yaml', 'analysis_options.yaml',
        }:
            continue
        target = src / path
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(SOURCE / path, target)
    # Gradle's bootstrap jar and scripts can be local Flutter-generated files.
    if not apple:
        with (src / 'android/gradle.properties').open('a') as settings:
            settings.write('\norg.gradle.workers.max=2\n')
        for filename in ('gradlew', 'gradle/wrapper/gradle-wrapper.jar'):
            wrapper = SOURCE / 'android' / filename
            if wrapper.is_file():
                shutil.copy2(wrapper, src / 'android' / filename)
    run('fvm', 'flutter', 'pub', 'get', '--offline', cwd=src)


def verify_images(dest, state):
    seen = set()
    invalid = []
    for png in sorted(dest.glob('*.png')):
        if png.name.startswith('failed-'):
            continue
        pixels = subprocess.check_output(['ffmpeg', '-v', 'error', '-i', png, '-vf', 'scale=180:320', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-'])
        colors = {pixels[i:i + 3] for i in range(0, len(pixels), 4) if pixels[i + 3] > 32}
        digest = hashlib.sha256(pixels).digest()
        if len(colors) < 12 or digest in seen:
            invalid.append(png.stem)
            continue
        seen.add(digest)
        state['captures'].append(png.stem)
    state.setdefault('failed_screens', []).extend(invalid)


def check_apple_disk(path):
    free = shutil.disk_usage(path).free
    if free < 13_000_000_000:
        raise RuntimeError(f'Simulator tour stopped to protect the 12 GB floor: {free} bytes free')
    return free


def stop_process(proc):
    if proc.poll() is None:
        os.killpg(proc.pid, signal.SIGTERM)
        try:
            proc.wait(timeout=15)
        except subprocess.TimeoutExpired:
            os.killpg(proc.pid, signal.SIGKILL)
            proc.wait(timeout=10)


def apple_build(command, src, log):
    deadline = time.monotonic() + 900
    with log.open('a') as stream:
        proc = subprocess.Popen(command, cwd=src, stdout=stream, stderr=subprocess.STDOUT,
                                start_new_session=True)
        try:
            while proc.poll() is None:
                check_apple_disk(src)
                if time.monotonic() > deadline:
                    raise TimeoutError(f'Simulator build exceeded its deadline: {command[0]}')
                try:
                    proc.wait(timeout=2)
                except subprocess.TimeoutExpired:
                    pass
            if proc.returncode:
                raise subprocess.CalledProcessError(proc.returncode, command)
        finally:
            stop_process(proc)


def await_driver(proc, dest, root, device, apple, adb):
    deadline = time.monotonic() + 420
    share_saved = False
    container = None
    while proc.poll() is None:
        if apple:
            check_apple_disk(root)
        if time.monotonic() > deadline:
            raise TimeoutError('Flutter drive exceeded its deadline')
        if not share_saved:
            if apple:
                if container is None:
                    info = subprocess.run([*SIM, 'get_app_container', device, APP, 'data'], capture_output=True, text=True)
                    if info.returncode == 0:
                        container = Path(info.stdout.strip()) / 'tmp/quick-tour'
                if container and (container / 'pending-share.txt').is_file():
                    image = root / 'share.png'
                    run(*SIM, 'io', device, 'screenshot', image, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    if subprocess.run([root / 'share-check', image]).returncode == 0:
                        shutil.copy2(image, dest / 'native-share-sheet.png')
                        (container / 'share-captured').touch()
                        share_saved = True
            else:
                pending = subprocess.run([*adb, 'shell', 'run-as', APP, 'find', 'cache', 'code_cache', '-name', 'pending-share.txt'],
                                         capture_output=True, text=True, timeout=10)
                if pending.returncode == 0 and pending.stdout.strip():
                    folder = Path(pending.stdout.strip()).parent
                    top = output(*adb, 'shell', 'dumpsys', 'activity', 'activities')
                    if re.search(r'(?:topResumedActivity|mResumedActivity).*ChooserActivity', top):
                        dump = '/data/local/tmp/templates-share-picker.xml'
                        run(*adb, 'shell', 'uiautomator', 'dump', dump, stdout=subprocess.DEVNULL, timeout=15)
                        tree = ET.fromstring(output(*adb, 'shell', 'cat', dump))
                        if not any('chooser' in node.get('resource-id', '').lower() or
                                   'intentresolver' in node.get('package', '') for node in tree.iter('node')):
                            continue
                        with (dest / 'native-share-sheet.png').open('wb') as image:
                            run(*adb, 'exec-out', 'screencap', '-p', stdout=image)
                        run(*adb, 'shell', 'input', 'keyevent', 'BACK')
                        run(*adb, 'shell', 'run-as', APP, 'touch', folder / 'share-captured')
                        share_saved = True
        try:
            proc.wait(timeout=0.6)
        except subprocess.TimeoutExpired:
            pass
    return proc.returncode


def run_tour(platform, dest):
    dest.mkdir(parents=True, exist_ok=True)
    if any(dest.iterdir()):
        raise ValueError(f'Choose an empty output directory: {dest}')
    baseline = set(REPORTS.iterdir())
    start = time.monotonic()
    root = Path(tempfile.mkdtemp(prefix='templates-tour-', dir='/private/tmp'))
    src = root / 'app'
    src.mkdir()
    apple = platform in ('iphone', 'ipad')
    ipad = platform == 'ipad'
    model_name = {'iphone': 'iPhone ', 'ipad': 'iPad '}.get(platform, '')
    name = f'UI Templates {model_name}tour {uuid.uuid4().hex[:7]}'
    sdk = Path(os.environ.get('ANDROID_HOME', Path.home() / 'Library/Android/sdk'))
    adb = [str(sdk / 'platform-tools/adb')]
    manager = sdk / 'cmdline-tools/latest/bin/avdmanager'
    env = {**os.environ, 'ANDROID_AVD_HOME': str(root / 'avds')}
    device = None
    emulator = None
    crash_before = None
    state = dict(platform=platform, name=name, scratch=str(root), screen='setup', captures=[])
    def save():
        (dest / 'summary.json').write_text(json.dumps(state, indent=2) + '\n')
    save()
    def crash_buffer():
        return output(*adb, 'logcat', '-b', 'crash', '-d', '-v', 'epoch', timeout=10)
    try:
        if apple:
            state['free_before_setup'] = check_apple_disk(root)
            state['source_revision'] = output('git', '-C', SOURCE, 'rev-parse', 'HEAD')
            save()
        prepare_project(src, apple, state.get('source_revision'))
        if apple:
            model = 'iPad (A16)' if ipad else 'iPhone 16'
            state.update(runtime=APPLE_RUNTIME, model=model, device_set=str(Path.home() / 'Library/Developer/CoreSimulator/Devices'))
            save()
            device = output(*SIM, 'create', name, model, APPLE_RUNTIME)
            state['device'] = device
            save()
            run(*SIM, 'boot', device)
            run(*SIM, 'bootstatus', device, '-b', timeout=240)
            build = ['ios', '--simulator', '--config-only']
            binary = 'build/ios/Debug-iphonesimulator/Runner.app'
        else:
            env['JAVA_HOME'] = env.get('JAVA_HOME') or '/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home'
            avd = name.replace(' ', '_')
            env_path = Path(env['ANDROID_AVD_HOME'])
            env_path.mkdir()
            package = 'system-images;android-36.1;google_apis_playstore;arm64-v8a'
            model = 'pixel_7' if platform == 'android-phone' else 'pixel_tablet'
            state.update(avd=avd, runtime=package, device_set=str(env_path))
            save()
            run(manager, 'create', 'avd', '-n', avd, '-k', package, '-d', model, input=b'no\n', env=env)
            config = env_path / (avd + '.avd') / 'config.ini'
            with config.open('a') as f:
                f.write(f'\navd.ini.displayname={name}\n')
            # The emulator allocates its own free console/adb ports.
            with socket.socket() as server:
                server.bind(('127.0.0.1', 0))
                server.listen()
                server.settimeout(90)
                port = str(server.getsockname()[1])
                with (root / 'emulator.log').open('w') as log:
                    emulator = subprocess.Popen(
                        [sdk / 'emulator/emulator', '-avd', avd, '-no-window', '-no-audio',
                         '-no-snapshot', '-cores', '2', '-feature', '-WiFiPacketStream',
                         '-report-console', f'tcp:{port}'],
                        env=env, stdout=log, stderr=subprocess.STDOUT,
                    )
                conn, _ = server.accept()
                with conn:
                    device = 'emulator-' + str(int(conn.recv(32)))
            state['device'] = device
            save()
            adb += ['-s', device]
            run(*adb, 'wait-for-device')
            deadline = time.monotonic() + 180
            while time.monotonic() < deadline:
                if emulator.poll() is not None:
                    raise RuntimeError('Emulator exited during boot; see emulator.log')
                boot = subprocess.run([*adb, 'shell', 'getprop', 'sys.boot_completed'], capture_output=True, text=True, timeout=20)
                if boot.returncode == 0 and boot.stdout.strip() == '1':
                    break
                time.sleep(0.5)
            else:
                raise TimeoutError('Android boot did not complete')
            crash_before = crash_buffer()
            build = ['apk', '--target-platform', 'android-arm64']
            binary = 'build/app/outputs/flutter-apk/app-debug.apk'
        state['screen'] = 'build'
        save()
        build_start = time.monotonic()
        defines = ['--dart-define-from-file=' + str(SOURCE / '.env')] if (SOURCE / '.env').is_file() else []
        flutter_build = ['fvm', 'flutter', 'build', *build, '--debug', '--no-pub', '-t', TARGET, *defines]
        if apple:
            apple_build(flutter_build, src, dest / 'build.log')
        else:
            run(*flutter_build, cwd=src, env=env, timeout=900)
        if apple:
            xcode_build = ['xcodebuild', '-quiet', '-jobs', '2', '-workspace', 'ios/Runner.xcworkspace',
                           '-scheme', 'Runner', '-configuration', 'Debug', '-destination', 'id=' + device,
                           '-derivedDataPath', root / 'DerivedData', 'BUILD_DIR=' + str(src / 'build/ios'),
                           'ONLY_ACTIVE_ARCH=YES', 'build']
            apple_build(xcode_build, src, dest / 'build.log')
        state['build_s'] = round(time.monotonic() - build_start, 2)
        state['screen'] = 'launch'
        save()
        if apple:
            run('swiftc', '-module-cache-path', root / 'SwiftCache', SOURCE / 'scripts/share_sheet.swift', '-o', root / 'share-check', timeout=90)
        with (dest / 'runner.log').open('w') as log:
            proc = subprocess.Popen(
                ['fvm', 'flutter', 'drive', '--no-pub', '--keep-app-running',
                 '--driver=test_driver/integration_test.dart', '--target=' + TARGET,
                 '--use-application-binary=' + binary, '-d', device],
                cwd=src, env=env, stdout=log, stderr=subprocess.STDOUT, start_new_session=True,
            )
            try:
                result = await_driver(proc, dest, root, device, apple, adb)
            finally:
                stop_process(proc)
        if result:
            raise RuntimeError('Flutter drive failed (see runner.log)')
    finally:
        try:
            log = dest / 'runner.log'
            data = src / 'build/integration_response_data.json'
            if apple and data.is_file():
                shutil.copy2(data, dest / 'response.json')
            report = json.loads(data.read_text()) if data.is_file() else {}
            if device and log.exists():
                export_start = time.monotonic()
                if apple:
                    container = Path(output(*SIM, 'get_app_container', device, APP, 'data'))
                    folder = container / 'tmp/quick-tour'
                    state['failed_screens'] = [f.read_text() for f in folder.glob('pending-*.txt')]
                    paths = sorted(folder.glob('*.png'))
                    for path in paths:
                        shutil.copy2(path, dest / path.name)
                else:
                    folder = output(*adb, 'shell', 'run-as', APP, 'find', 'cache', 'code_cache', '-type', 'd', '-name', 'quick-tour')
                    if folder not in ('cache/quick-tour', 'code_cache/quick-tour'):
                        raise RuntimeError('Android capture directory missing')
                    names = output(*adb, 'shell', 'run-as', APP, 'ls', folder).splitlines()
                    for filename in names:
                        if filename == 'share-captured':
                            continue
                        if re.fullmatch(r'pending-[a-zA-Z]+\.txt', filename):
                            state.setdefault('failed_screens', []).append(output(*adb, 'exec-out', 'run-as', APP, 'cat', folder + '/' + filename))
                            continue
                        if not re.fullmatch(r'[a-z0-9-]+\.png', filename):
                            raise ValueError(filename)
                        with (dest / filename).open('wb') as f:
                            run(*adb, 'exec-out', 'run-as', APP, 'cat', folder + '/' + filename, stdout=f)
                verify_images(dest, state)
                state['export_s'] = round(time.monotonic() - export_start, 2)
                if ipad and len(state['captures']) != 68:
                    raise RuntimeError(f"Incomplete iPad screenshot inventory: {len(state['captures'])}/68")
                if report.get('screens') and sorted(report['screens']) == sorted(state['captures']):
                    state.update(navigation_s=report['navigation_ms'] / 1000, capture_s=report['capture_ms'] / 1000, screen='complete')
                elif state.get('failed_screens'):
                    state['screen'] = ', '.join(state['failed_screens'])
                elif not state.get('screen') or state['screen'] == 'launch' or report:
                    raise RuntimeError('Missing screen evidence')
        finally:
            try:
                crashes = []
                for path in set(REPORTS.iterdir()) - baseline:
                    if not path.is_file() or path.suffix not in ('.ips', '.crash'):
                        continue
                    content = path.read_text(errors='replace')
                    if path.suffix == '.ips':
                        # Apple's IPS header identifies the crashed process's bundle.
                        lines = content.splitlines()
                        if not lines:
                            continue
                        try:
                            header = json.loads(lines[0])
                        except json.JSONDecodeError:
                            if APP in content:
                                raise
                            continue
                        belongs = header.get('bundleID') == APP
                    else:
                        belongs = re.search(r'^Identifier:\s+' + re.escape(APP) + r'\s*$', content, re.M)
                    if belongs:
                        crashes.append(path.name)
                if crash_before is not None:
                    try:
                        buffer = crash_buffer()
                    except (subprocess.SubprocessError, OSError) as error:
                        state['crash_check_error'] = str(error)
                    else:
                        previous = set(crash_before.splitlines())
                        new_lines = [line for line in buffer.splitlines() if line not in previous]
                        if any(APP in line for line in new_lines):
                            crashes.extend(new_lines)
                state['crashes'] = crashes
                if crashes:
                    state['screen'] = f"crash during {state['screen']}"

            finally:
                save()
                if apple and device:
                    device_root = Path(state['device_set']) / device
                    state['device_kib'] = int(output('du', '-sk', device_root).split()[0])
                    state['free_before_device_cleanup'] = shutil.disk_usage(device_root).free
                    subprocess.run([*SIM, 'shutdown', device])
                    for attempt in range(2):
                        subprocess.run([*SIM, 'delete', device])
                        if device not in output(*SIM, 'list', 'devices', '-j'):
                            break
                    else:
                        raise RuntimeError('Simulator cleanup failed: ' + device)
                    state['free_after_device_cleanup'] = shutil.disk_usage(root).free
                if emulator:
                    if state['screen'] != 'complete':
                        shutil.copy2(root / 'emulator.log', dest / 'emulator.log')
                    emulator.terminate()
                    try:
                        emulator.wait(timeout=30)
                    except subprocess.TimeoutExpired:
                        emulator.kill()
                        emulator.wait(timeout=10)
                    # adb can list a retired serial briefly, or reassign its port.
                    deadline = time.monotonic() + 20
                    while device and device in output(str(sdk / 'platform-tools/adb'), 'devices'):
                        identity = subprocess.run([*adb, 'emu', 'avd', 'name'], capture_output=True, text=True, timeout=5)
                        if identity.returncode == 0 and avd not in identity.stdout.splitlines():
                            break
                        if time.monotonic() >= deadline:
                            save()
                            raise RuntimeError(f'Emulator cleanup unverified: {device} ({avd})')
                        time.sleep(0.3)
                state['scratch_kib'] = int(output('du', '-sk', root).split()[0])
                state['free_before_cleanup'] = shutil.disk_usage(root).free
                shutil.rmtree(root)
                state['free_after_cleanup'] = shutil.disk_usage(dest).free
                state.update(cleaned=not root.exists(), total_s=round(time.monotonic() - start, 2))
                save()
                crash_status = 'crash check unavailable' if 'crash_check_error' in state or 'crashes' not in state else f"{len(state['crashes'])} crash reports"
                print(f"{platform}: {state['screen']}, {len(state['captures'])} PNGs, {crash_status}.", flush=True)
                for label, key in (('Build', 'build_s'), ('Navigation', 'navigation_s'), ('Capture', 'capture_s'),
                                   ('Export', 'export_s'), ('Total', 'total_s')):
                    if key in state:
                        print(f"{label}: {state[key]:.1f}s", flush=True)
                print(f"Device and workspace removed. Summary: {dest / 'summary.json'}", flush=True)
    if state['screen'] != 'complete' or state['crashes'] or state.get('crash_check_error'):
        raise RuntimeError('Incomplete tour or new crash report')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('platform', choices=['iphone', 'android-phone', 'ipad', 'android-tablet'])
    parser.add_argument('output', type=Path)
    parser.add_argument('--resume-android-tablet', type=Path, metavar='SCREEN_NAMES_JSON',
                        help='Capture the named missing screens before the full Android tablet tour')
    args = parser.parse_args()
    screens = None
    if args.resume_android_tablet:
        if args.platform != 'android-tablet':
            parser.error('--resume-android-tablet requires android-tablet')
        screens = json.loads(args.resume_android_tablet.read_text())
        if (not isinstance(screens, list) or not screens or
                not all(isinstance(name, str) and re.fullmatch(r'[a-z0-9-]+', name) for name in screens) or
                len(set(screens)) != len(screens)):
            parser.error('Provide a JSON array of distinct screenshot names')
        screens = sorted(screens)
    def stop(signum, frame):
        raise KeyboardInterrupt

    signal.signal(signal.SIGTERM, stop)
    if args.platform == 'android-tablet':
        from quick_tour_tablet import run_tablet

        run_tablet(args.output.resolve(), screens)
    else:
        run_tour(args.platform, args.output.resolve())
