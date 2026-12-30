"""Prevent release-only stream misalignment before exporting or publishing."""
from pathlib import Path
import re

def check_script(name, text):
    # Godot strips the entire assertion in release builds.
    for match in re.finditer(r'(?m)^\s*assert\s*\(\s*[^\n]*?\.(?:get_(?:u?\d+|float|double|buffer|data|var|line|string)|read\w*|seek\w*|pop_\w+)\s*\(', text):
        raise ValueError(f'{name}: move stream reads and mutations outside assert()')

def check_size(pack):
    if len(pack) > 12 * 1024 * 1024:
        raise ValueError('Update exceeds the 12 MiB download limit of older clients')

def release_notes(root, rev):
    """Read the player-facing history and reject an incomplete official release."""
    path = root / '更新日志.md'
    blocks = re.split(r'(?m)^##[ \t]+', path.read_text(encoding='utf-8-sig'))[1:]
    notes = {}
    previous = None
    for block in blocks:
        version, _, body = block.partition('\n')
        version = version.strip()
        if not re.fullmatch(r'v\d+\.\d+\.\d+(?:\.\d+)?', version):
            raise ValueError(f'更新日志标题不正确：{version}')
        if version in notes:
            raise ValueError(f'更新日志版本重复：{version}')
        key = tuple(map(int, version[1:].split('.')))
        if previous is not None and key >= previous:
            raise ValueError(f'更新日志须按版本从新到旧排列：{version}')
        previous = key
        text = ' '.join(body.split())
        if not text or text in {'待补充', '待填写', 'TODO'}:
            raise ValueError(f'请填写 {version} 的更新内容')
        notes[version] = text
    published = {int(p.stem) for p in (root / 'updates').glob('[0-9][0-9][0-9].json')}
    expected = {f'v0.2.{v-200}' for v in published | {rev}}
    missing = expected - notes.keys()
    if missing:
        raise ValueError('请在更新日志.md 补齐以下版本：' + '、'.join(sorted(missing)))
    return notes

if __name__ == '__main__':
    for path in Path('game').glob('*.gd'):
        check_script(path, path.read_text(encoding='utf-8-sig'))
