#!/usr/bin/env python3
"""다국어 카탈로그 검사 (GitHub Actions 전용).

컴파일러가 SWIFT_EMIT_LOC_STRINGS=YES 로 남긴 .stringsdata(코드의 번역 대상 글자 목록)를 읽어
Resources/Localizable.xcstrings 에 영어 번역이 빠진 글자가 없는지 확인한다.

    python3 ci/l10n_check.py <Localizable.xcstrings> <검색 폴더>... [--report 파일] [--stale]

- 빠진 키가 있으면 목록을 찍고 1 로 끝난다 (--report 파일에도 남긴다).
- DEBUG 전용 화면(파일 이름이 Debug 로 시작)과 글자가 없는 키("%lld" 등)는 검사하지 않는다.
- --stale: 카탈로그에 있지만 코드에서 쓰지 않는 키를 경고로 보여 준다 (실패로 치지 않음).
"""
import json
import os
import re
import sys


def load_stringsdata(path):
    with open(path, "rb") as f:
        raw = f.read()
    try:
        return json.loads(raw)
    except ValueError:
        print(f"::warning::.stringsdata 를 JSON 으로 읽지 못했어요: {path} — 앞부분: {raw[:200]!r}")
        return None


def extracted_keys(roots):
    """(키, 표 이름) → 원본 파일 이름 집합"""
    keys = {}
    files = 0
    for root in roots:
        for dirpath, _, names in os.walk(root):
            for name in names:
                if not name.endswith(".stringsdata"):
                    continue
                data = load_stringsdata(os.path.join(dirpath, name))
                if not data:
                    continue
                files += 1
                source = os.path.basename(data.get("source", name))
                for table, entries in (data.get("tables") or {}).items():
                    for entry in entries:
                        key = entry.get("key")
                        if key is None:
                            continue
                        keys.setdefault((key, table), set()).add(source)
    return keys, files


def has_letters(key):
    return re.search(r"[A-Za-z가-힣]", re.sub(r"%(\d+\$)?(lld|ld|d|@|lf|f|%)", "", key)) is not None


def main():
    args = sys.argv[1:]
    report = None
    stale = False
    if "--report" in args:
        i = args.index("--report")
        report = args[i + 1]
        del args[i:i + 2]
    if "--stale" in args:
        args.remove("--stale")
        stale = True
    catalog_path, roots = args[0], args[1:]

    with open(catalog_path, encoding="utf-8") as f:
        catalog = json.load(f)["strings"]

    keys, files = extracted_keys(roots)
    print(f"stringsdata 파일 {files}개, 뽑은 키 {len(keys)}개, 카탈로그 키 {len(catalog)}개")
    if files == 0:
        print("::error::.stringsdata 가 없어요 (SWIFT_EMIT_LOC_STRINGS=YES 로 빌드했는지 확인)")
        return 1

    missing = []
    used = set()
    for (key, table), sources in sorted(keys.items()):
        if table != "Localizable":
            continue
        if all(s.startswith("Debug") for s in sources):
            continue
        used.add(key)
        if not has_letters(key):
            continue
        entry = catalog.get(key)
        en = (entry or {}).get("localizations", {}).get("en")
        if en is None:
            missing.append((key, sorted(sources), "없음" if entry is None else "영어 번역 없음"))

    lines = [f"{key!r}\t{why}\t{', '.join(srcs)}" for key, srcs, why in missing]
    if report:
        with open(report, "w", encoding="utf-8") as f:
            f.write("\n".join(lines) + ("\n" if lines else ""))
    for line in lines:
        print("MISSING\t" + line)

    if stale:
        unused = sorted(k for k in catalog if k not in used)
        for key in unused:
            print(f"UNUSED\t{key!r}")
        print(f"코드에서 찾지 못한 카탈로그 키 {len(unused)}개 (경고)")

    if missing:
        print(f"::error::Localizable.xcstrings 에 영어 번역이 빠진 글자 {len(missing)}개")
        return 1
    print("L10N CHECK PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
