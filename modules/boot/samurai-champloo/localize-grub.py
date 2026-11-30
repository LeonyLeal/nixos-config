from pathlib import Path
import os
import re
import subprocess
import sys
from tempfile import NamedTemporaryFile


def localize(contents, distro):
    prefix = re.escape(distro)
    contents = re.sub(
        rf'^(\s*submenu "){prefix} - All configurations(" --class submenu \{{)$',
        r'\g<1>Gerações anteriores\2', contents, flags=re.MULTILINE,
    )
    generation = re.compile(
        rf'^(\s*(?:menuentry|submenu) "){prefix} - Configuration (\d+)'
        r'( - Default)? \((\d{4})-(\d{2})-(\d{2}) - [^"\n]+\)(" .+)$',
        re.MULTILINE,
    )

    def rename(match):
        start, number, default, year, month, day, end = match.groups()
        suffix = " Padrão" if default else ""
        return f"{start}Geração {number}  {day}/{month}/{year}{suffix}{end}"

    return generation.sub(rename, contents)


def rewrite(config, script_check, distro):
    original = config.read_text(encoding="utf-8")
    translated = localize(original, distro)
    if translated == original:
        return

    mode = config.stat().st_mode
    with NamedTemporaryFile(mode="w", dir=config.parent, prefix=".grub-champloo-",
                            encoding="utf-8", delete=False) as temporary:
        updated = Path(temporary.name)
        temporary.write(translated)
    try:
        os.chmod(updated, mode & 0o777)
        subprocess.run([script_check, updated], check=True)
        os.replace(updated, config)
    finally:
        updated.unlink(missing_ok=True)


if __name__ == "__main__":
    rewrite(Path(sys.argv[1]), sys.argv[2], sys.argv[3])
