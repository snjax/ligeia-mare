"""Shorten scene.frag before Brotli compression. No runtime Python."""
import re
import string
import sys
from collections import Counter

version, text = sys.stdin.read().split('\n', 1)
text = re.sub(r'//[^\n]*|/\*[\s\S]*?\*/', ' ', text)
word = re.compile(r'(?<![.\w])\w+')
declaration = re.compile(r'\b(?:float|int|vec[234]|mat2|bool|sampler2D)\s+(\w+)')
alphabet = string.ascii_uppercase + string.ascii_lowercase


def names(code):
    # Initialised declarations with several variables, e.g. float a=0.,b=1.
    return set(declaration.findall(code) + re.findall(r',\s*(\w+)\s*=(?!=)', code))


def split(code):
    """Top-level declarations and complete function bodies in our shader."""
    depth = start = 0
    for i, c in enumerate(code):
        depth += (c == '{') - (c == '}')
        if depth == 0 and c in ';}':
            yield code[start:i+1]
            start = i+1
    assert depth == 0 and not code[start:].strip()


def frequent(code, allowed):
    return [n for n, _ in Counter(w for w in word.findall(code) if w in allowed).most_common()]


parts = list(split(text))
globals_ = set()
for part in parts:
    globals_.update(names(part.split('(', 1)[0] if part.endswith('}') else part))
# Stable order chosen for compression across this shader's functions.
order = """terrain sat n color fb square cloud haze rain
time relief rnd spin pixel v sea sun shore
wave shower amplitude sky stones wear zenith fog beach
sole detail groundHit planet rock randomMap runUp energy surfaceHit
pebbles wind drops grain land""".split()
ordered = [n for n in order if n in globals_]
ordered.extend(sorted(globals_ - set(ordered)))
shared = dict(zip(ordered, alphabet))
assert len(shared) == len(globals_)
assert shared["v"] == "O", "Update the uniform name in ports/core.inc"
out = []
for part in parts:
    # Reuse short identifiers in different functions. Reserve global names
    # that this function uses. Never replace swizzles or builtins.
    used = set(word.findall(part))
    taken = {shared[n] for n in used & globals_}
    local = frequent(part, names(part) - globals_)
    pool = [c for c in alphabet if c not in taken] + ['z' + c for c in alphabet]
    assert len(local) <= len(pool)
    rename = {**shared, **dict(zip(local, pool))}
    out.append(word.sub(lambda m: rename.get(m[0], m[0]), part))
text = re.sub(r'\s+', ' ', ''.join(out)).strip()
text = re.sub(r'(?<=[^\w.]) | (?=[^\w.])', '', text)
print(version)
print(text)
