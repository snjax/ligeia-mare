"""Lower the scene to GLSL 4.10 for a core context, including Apple's."""
import sys

source = sys.stdin.read()
source = source.replace('430 compatibility', '410 core')
source = source.replace('layout(location=0) uniform', 'uniform')
source = source.replace('layout(binding=0) uniform', 'uniform')
source = source.replace('unpackUnorm4x8(uint(int(round(512.*land(tile)))))',
                        'vec4(mod(floor(round(512.*land(tile))/vec2(1,256)),256.)/255.,0,1)')
# Apple's compiler requires constant expressions for global initializers.
init = []
for line in source.splitlines():
    if not line.startswith(('float ', 'vec3 ')) or not line.endswith(';'):
        continue
    kind, expr = line[:-1].split(' ', 1)
    source = source.replace(line, kind + ' ' + expr.partition('=')[0] + ';')
    init.append(expr + ';')
# Separate uniform-dependent initializers shared by multiple functions.
source = source.replace('float time;', 'float time;float rain;float cloud;float wind;')
source = source.replace('void main(){', 'void main(){' + ''.join(init))
# The Apple software renderer aggressively unrolls loops nested inside
# the terrain and wave tracers. Clock time is always non-negative, so the
# starting index is still zero but stays dynamic until drawing the frame.
source = source.replace('float time;', 'int first;float time;')
source = source.replace('void main(){', 'void main(){first=int(v[0].w<0.);')
source = source.replace('int i=0;', 'int i=first;').replace('int k=0;', 'int k=first;')
source = source.replace('int i=7;', 'int i=first+7;')
source = source.replace('j=.05;', 'j=.05+first;')
print(source)
