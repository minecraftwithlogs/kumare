"""Independent, pinned kumare Fabric components and per-instance graphics presets."""
from contextlib import contextmanager

import hashlib
import http.client
import json
import os
from pathlib import Path
import tempfile
import urllib.request

import engine
from engine import LaunchError

PACKS = json.loads(Path(__file__).with_name('geni.json').read_text())
PRESETS = {'fast': 'Maks. FPS', 'balanced': 'Balans'}
DATA_VERSION = {'1.21.11':4671, '26.1.2':4790, '26.2':4903}
CORE = {'geni-launcher.jar', *(mods['fabric-api']['file'] for mods in PACKS.values())}


def write(path, data):
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as out:
        temp = Path(out.name)
        try:
            out.write(data)
            out.close()
            os.replace(temp, path)
        finally:
            temp.unlink(missing_ok=True)


@contextmanager
def locked(folder):
    import win32file, win32con, pywintypes
    try:
        lock = win32file.CreateFile(str(folder/'.twinlaunch.lock'), win32con.GENERIC_WRITE,
            0, None, win32con.OPEN_ALWAYS, win32con.FILE_ATTRIBUTE_NORMAL, None)
    except pywintypes.error as exc:
        if exc.winerror == 32:
            raise LaunchError('Ten profil jest już uruchomiony.') from None
        raise LaunchError('Nie można zablokować katalogu profilu.') from None
    try:
        yield int(lock)
    finally:
        lock.Close()


def valid(path, spec):
    if path.is_symlink() or not path.is_file() or path.stat().st_size != spec['size']:
        return False
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha512').hexdigest() == spec['sha512']


def has_via(directory, managed=None):
    """Respect installed replacements and explicit .disabled choices."""
    from mods import metadata
    for path in directory.glob('*.jar*'):
        if path.name==managed or path.is_symlink() or not path.is_file():
            continue
        if path.name.endswith(('.jar','.jar.disabled')) and metadata(path).get('id') in ('viafabric','viafabricplus'):
            return True
    return False


# https://github.com/aurickk/OpSec/releases/tag/V1.1.7.1
OPSEC = {
    '1.21.11': ('1.21.11', '999da53ce2c33e3a9690a63add35c13067b9b2a8a575a08e77209954e1d5fcae'),
    '26.1.2': ('26.1-26.1.2', '960352a37f4281e7aee72dceaca096388ee47ee907b9d778a9e56ae6c1ea7dba'),
    '26.2': ('26.2', 'a80439fa80edc18c317faf44fe8f0d54fef2196a97cca713287fe633a17779a1'),
}


class ReleaseRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        from urllib.parse import urlsplit
        target = urlsplit(newurl)
        if target.scheme != 'https' or target.netloc not in (
                'release-assets.githubusercontent.com', 'objects.githubusercontent.com'):
            return None
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def install_opsec(version, folder, report):
    """Run under the instance lock after the standard pack has been installed."""
    from mods import metadata
    directory = folder/'mods'
    if directory.is_symlink() or version not in OPSEC:
        return
    # Compatibility profiles keep all optional bundled mods disabled.
    if not any((directory/spec['file']).is_file() for key,spec in PACKS[version].items()
               if key != 'fabric-api'):
        return
    game, digest = OPSEC[version]
    name = f'opsec-{game}+v1.1.7.1.jar'
    path = directory/name
    disabled = directory/(name+'.disabled')
    if disabled.exists() or disabled.is_symlink() or path.is_symlink():
        return
    if path.exists():
        if not path.is_file() or path.stat().st_size>2**20 or hashlib.sha256(path.read_bytes()).hexdigest()!=digest:
            raise LaunchError('Nieprawidłowa suma SHA-256 pliku '+name+'. Sprawdź plik w katalogu mods.')
        return
    for other in directory.glob('*.jar*'):
        if (other.name.endswith(('.jar','.jar.disabled')) and not other.is_symlink()
                and other.is_file() and metadata(other).get('id')=='opsec'):
            return
    url = 'https://github.com/aurickk/OpSec/releases/download/V1.1.7.1/'+name.replace('+','%2B')
    report('Pobieram OpSec 1.1.7.1 z GitHub…')
    try:
        with urllib.request.build_opener(ReleaseRedirect).open(url, timeout=12) as response:
            data = response.read(2**20+1)
    except (OSError, ValueError, http.client.HTTPException):
        report('Nie udało się pobrać OpSec. Gra uruchomi się bez niego. Ponowię przy następnym starcie.')
        return
    if hashlib.sha256(data).hexdigest()!=digest:
        raise LaunchError('Błąd sumy SHA-256 pobranego OpSec. Plik został odrzucony.')
    write(path, data)
    report('Zainstalowano OpSec 1.1.7.1.')


def via_download(spec):
    """Use Modrinth's filename for the pinned legacy build. Verify bytes against geni.json."""
    release=spec['modrinth_version']
    request=urllib.request.Request('https://api.modrinth.com/v2/version/'+release,
                                  headers={'User-Agent':'kumare/2.12 (Minecraft launcher)'})
    try:
        with urllib.request.build_opener(engine.NoRedirect).open(request,timeout=8) as response:
            metadata=json.loads(response.read(256*1024))
        item=next(f for f in metadata['files'] if f['primary'])
        if (metadata['id']==release and metadata['project_id']=='YlKdE5VK'
                and item['hashes']['sha512']==spec['sha512']
                and item['url'].startswith(f'https://cdn.modrinth.com/data/YlKdE5VK/versions/{release}/')):
            return item['url']
    except (OSError,ValueError,TypeError,KeyError,AttributeError,StopIteration):
        pass
    raise LaunchError('Nie udało się potwierdzić wydania ViaFabric.')


def install(version, folder, report, minimal=False):
    report('Sprawdzam mody kumare…')
    mods = folder/'mods'
    if mods.is_symlink():
        raise LaunchError('Sprawdź katalog modów kumare.')
    mods.mkdir(exist_ok=True)
    for ident, spec in PACKS[version].items():
        name = spec['file']
        if Path(name).name != name or not name.endswith('.jar'):
            raise LaunchError('Nieprawidłowa ścieżka moda kumare.')
        path = mods/name
        off = mods/(name+'.disabled')
        if path.is_symlink() or off.is_symlink() or (off.exists() and path.exists()):
            raise LaunchError('Sprawdź pliki moda '+name)
        if ident=='viafabric' and not path.exists() and not off.exists() and has_via(mods,name):
            continue
        if ident != 'fabric-api' and (off.exists() or (minimal and not path.exists())):
            path = off
        if valid(path,spec):
            continue
        cache = engine.SEED/'mods'/name if ident=='viafabric' else engine.SEED/'geni'/version/name
        if valid(cache,spec):
            data = cache.read_bytes()
        else:
            url = via_download(spec) if 'modrinth_version' in spec else spec['url']
            if not url.startswith('https://cdn.modrinth.com/data/'):
                raise LaunchError('Nieznany adres moda kumare.')
            report('Pobieram '+name+'…')
            try:
                with urllib.request.build_opener(engine.NoRedirect).open(url,timeout=30) as response:
                    data = response.read(spec['size']+1)
            except OSError as exc:
                raise LaunchError('Nie udało się pobrać '+name+'. Sprawdź połączenie.') from exc
        if len(data)!=spec['size'] or hashlib.sha512(data).hexdigest()!=spec['sha512']:
            raise LaunchError('Błąd sumy SHA-512 pliku '+name)
        write(path,data)
    engine.install_geni(version,folder)


VIDEO_CHOICES = {
    'renderDistance': list(map(str, range(2,33))),
    'simulationDistance': list(map(str, range(5,33))),
    'maxFps': list(map(str, range(10,261,10))),
    'particles': ['0','1','2'],
    'mipmapLevels': list(map(str, range(5))),
    'biomeBlendRadius': list(map(str, range(8))),
    'entityDistanceScaling': [str(n/4) for n in range(2,21)],
    'enableVsync': ['false','true'],
    'entityShadows': ['false','true'],
    'ao': ['false','true'],
}


def read_options(version, path, original=None):
    if path.is_symlink() or (path.exists() and not path.is_file()):
        raise LaunchError('Sprawdź plik options.txt.')
    if path.exists():
        original = path.read_text()
    options = dict(version=str(DATA_VERSION[version]),lang='pl_pl')
    for line in (original or '').splitlines():
        key,sep,value = line.partition(':')
        if sep:
            options[key]=value
    return options


def apply_preset(options, preset):
    fast = preset == 'fast'
    options.update(graphicsPreset='"custom"',enableVsync='false',maxFps='260',
        renderDistance='8' if fast else '12',simulationDistance='5' if fast else '8',
        particles='2' if fast else '1',entityShadows='false',renderClouds='"false"',
        biomeBlendRadius='0' if fast else '2',entityDistanceScaling='0.75' if fast else '1.0',
        ao='false' if fast else 'true',mipmapLevels='2' if fast else '4',
        chunkSectionFadeInTime='0.0' if fast else '0.5',improvedTransparency='false',
        weatherRadius='3' if fast else '8',cutoutLeaves='false' if fast else 'true',
        prioritizeChunkUpdates='0' if fast else '1',inactivityFpsLimit='"afk"',
        menuBackgroundBlurriness='0' if fast else '3')


def save_options(path, options):
    backup = path.with_name('options.before-geni.txt')
    if path.exists() and not backup.exists():
        write(backup,path.read_bytes())
    write(path,''.join(f'{key}:{value}\n' for key,value in options.items()).encode())


def graphics(version,folder,preset,original=None):
    if preset not in PRESETS:
        raise LaunchError('Wybierz tryb wydajności.')
    path = folder/'options.txt'
    options = read_options(version,path,original)
    apply_preset(options,preset)
    save_options(path,options)


def video_options(version,folder,change):
    path = folder/'options.txt'
    options = read_options(version,path)
    if not path.exists():
        # Match the first launch, without creating files just for opening the tab.
        apply_preset(options,'fast')
    if change:
        if len(change)!=2 or change[1] not in VIDEO_CHOICES.get(change[0],()):
            raise LaunchError('Nieprawidłowa opcja grafiki.')
        options['graphicsPreset']='"custom"'
        options[change[0]]=change[1]
        save_options(path,options)
    return {name:options.get(name,'') for name in VIDEO_CHOICES}
