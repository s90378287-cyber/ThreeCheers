#!/usr/bin/env python3
"""XcodeGen 이 만든 project.pbxproj 의 knownRegions 에 ko · en 이 들어 있게 한다 (CI 전용).

XcodeGen 은 .lproj 폴더로만 지역 목록을 만들어서, String Catalog(.xcstrings)만 쓰는 이 프로젝트에서는
en 이 빠질 수 있다. 빠지면 영어 번역이 빌드에 들어가지 않을 수 있어 xcodegen generate 바로 뒤에 맞춘다.

    python3 ci/ensure_known_regions.py ci/ThreeCheersCI.xcodeproj/project.pbxproj
"""
import re
import sys

REQUIRED = ["Base", "en", "ko"]


def main(path):
    text = open(path, encoding="utf-8").read()
    match = re.search(r"knownRegions = \((.*?)\);", text, re.S)
    if not match:
        print(f"::error::knownRegions 를 찾지 못했어요: {path}")
        return 1
    current = [r.strip().strip('"') for r in match.group(1).split(",") if r.strip()]
    print("knownRegions (before):", current)
    regions = sorted(set(current) | set(REQUIRED), key=lambda r: (r != "Base", r))
    body = "".join(f"\n\t\t\t\t{r}," for r in regions) + "\n\t\t\t"
    text = text[:match.start(1)] + body + text[match.end(1):]
    open(path, "w", encoding="utf-8").write(text)
    print("knownRegions (after):", regions)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
