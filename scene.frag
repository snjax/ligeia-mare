#version 430 compatibility
layout(location=0) uniform vec4 v[71];
layout(binding=0) uniform sampler2D randomMap;
layout(location=0) out vec4 color;

// Units near the camera are metres and seconds. +z looks west.
float time=v[0].w, rain=v[3].w, cloud=clamp(v[4].x,0.,1.), wind=v[4].y;
float pixel=1.19*v[1].z/v[5].x;
vec3 sun=v[3].xyz;
const mat2 spin=mat2(.8,.6,-.6,.8);
const vec3 zenith=vec3(0,1,0);
float sat(float x){return clamp(x,0.,1.);}
float square(float x){return x*x;}
vec2 rnd(vec2 p){return textureLod(randomMap,(p+.5)/256.,0.).rg;}
float n(vec2 p){
    // Filter in FP32. Hardware subtexel rounding otherwise turns the
    // height derivatives of long wavelengths into lines on the ground.
    vec4 h=textureGather(randomMap,(floor(p)+1.)/256.);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(h.w,h.z,f.x),mix(h.x,h.y,f.x),f.y);
}
float fb(vec2 p){
    float f=0.,a=.5;
    for(int i=0;i<6;i++){
        f+=a*n(p);
        p=2.06*spin*p+3.7;
        a*=.5;
    }
    return f;
}

// Tangent plane at the apparent centre of the oblate planet. The ring
// plane is almost edge-on. Its line of nodes follows the local equator.
vec3 planet(vec3 d,vec3 sky){
    vec3 a=normalize(v[2].xyz);
    vec3 up=vec3(.22495,.97437,0);
    if(dot(a,d)<.99||v[1].w==0.)return sky;
    vec3 right=normalize(cross(up,a));
    up=cross(a,right);
    vec2 q=vec2(dot(d,right),dot(d,up))/v[2].w;
    float x=abs(q.x),w=pixel/v[2].w;
    float l=q.y/.902;
    float r=length(vec2(x,l));
    if(r<1.+w){
        vec3 norm=normalize(right*q.x+up*l/.902-a*sqrt(max(0.,1.-r*r)));
        float light=dot(norm,sun);
        float bands=.045*sin(l*40.)+.025*sin(l*117.)+.034*sin(l*21.);
        vec3 body=sky*(.36+bands+.16*l)+vec3(3.3,1.92,.85)*sqrt(max(0.,light))*(1.+bands);
        sky=mix(sky,body,.85*(1.-smoothstep(1.-w,1.+w,r)));
    }
    float rings=1.-smoothstep(.0,max(w*1.25,.012),abs(q.y));
    if(x<2.27)sky+=vec3(1.5,1.,.46)*rings*(x<1.24?.07:x<1.526?.28:x<1.95?1.:x<2.03?.06:.74);
    return sky;
}

vec3 haze(vec3 d){
    float mu=sat(dot(sun,d));
    float h=exp(-max(0.,d.y)*7.);
    vec3 c=mix(vec3(.246,.072,.018),vec3(1.4,.63,.188),h);
    return (c+vec3(.64,.258,.067)*pow(mu,5.))*(1.-.61*cloud);
}

// Wind-sheared methane clouds. Each slice has its own velocity, a
// height-dependent condensation level and a short shadow toward the sun.
vec3 sky(vec3 d,bool mirror){
    vec3 c=mix(planet(d,haze(d)),haze(d),rain*.83);
    float b=length(d-sun);
    c+=vec3(1.,.695,.26)*(.028/(.003+b*b)+.0023/(.0001+b*b))*(1.-.94*cloud);
    if(d.y<.001)return c;
    float h=d.y+sqrt(d.y*d.y+.013);
    vec2 uv=d.xz/h;
    float t=time*.021;
    vec2 p=uv*vec2(2.3,6.)+vec2(t,-t*.24);
    float f=fb(p+2.*rnd(.6*p+t));
    c+=vec3(.61,.335,.13)*smoothstep(.37,.73,f)*sat(d.y*4.);
    float alpha=0.;
    vec3 scatter=vec3(0.);
    int count=mirror?6:18;
    float jitter=n(gl_FragCoord.xy);
    for(int i=0;i<count;i++){
        float z=(float(i)+jitter)/float(count);
        vec2 q=uv*vec2(2.35,3.15)*(.96+z*.094)+vec2(t*2.+.27*z*sin(t),.22*t)+11.;
        q+=.51*(rnd(q*.83+t*.42)-.5)+.16*(rnd(4.*q-t)-.5);
        float fine=fb(q*5.+.38*t+z*.23);
        float vapor=fb(q)+.59*(fine-.48);
        float density=sat((vapor-.55+cloud*.196-.59*square(z-.46))*5.);
        float light=sat(.47+z*.65-.94*density+2.38*(vapor-fb(q+.19*sun.xz)));
        vec3 col=mix(vec3(.192,.123,.104),vec3(1.82,1.14,.54),light);
        col*=1.+.21/(.07+b);
        float a=(1.-alpha)*(1.-exp(-density*9./float(count)));
        scatter+=a*col;
        alpha+=a;
    }
    float fade=smoothstep(.008,.18,d.y)*(.6+.4*v[1].w);
    c=c*(1.-alpha*fade)+scatter*(1.-cloud*.64)*fade;
    return c;
}

// The signed shore coordinate is shared by the large relief, swash and shoaling.
float beach(vec2 p){
    float z=p.y;
    float a=2.1-p.x-.30*z+3.7*sin(z*.082)+4.*smoothstep(26.,55.,z);
    float b=p.x-51.-.39*z+25.*sin(z*.023);
    float s=max(a,b)+(n(p*.038)-.5)*6.;
    s+=(n(p*.006)-.5)*min(150.,length(p)*.32);
    return s+(n(p*.021)-.5)*min(34.,max(0.,length(p)-12.)*.185);
}

float shore(vec2 p){
    float s=beach(p);
    return s+.78*sin(p.y*.57)*(1.-smoothstep(8.,42.,p.x))+(n(p*.29)-.5)*1.36;
}

float relief(vec2 p,float s){
    float hills=smoothstep(1.,45.,s);
    float ridge=1.-abs(n(.017*p+1.3)-.48)*1.65;
    float f=fb(p*vec2(.051,.082));
    return .102*s/(1.+abs(s)*.005)+(.17+.053*min(abs(s),50.))*(f-.5)
        +hills*(1.+16.*n(p*.009)+8.*ridge*ridge+9.*f)
        +smoothstep(1.,13.,s)*ridge*(3.5*f-.54);
}
float land(vec2 p){return relief(p,shore(p));}

// Warp cell centres and keep each stone's whole footprint inside its cell.
float stones(vec2 p,float size){
    p/=size;
    vec2 r=rnd(floor(p)+27.);
    vec2 q=fract(p)-.5+(r-.5)*.18;
    q.x+=(r.x-.5)*.58*q.y;
    q.y*=1.+.62*r.x;
    float radius=.294*pow(r.y,2.16);
    q*=.94+.18*r.x;
    float h=max(0.,square(radius)-dot(q,q));
    return size*pow(h,.57)*(.55+.48*r.x);
}

float pebbles(vec2 p){
    vec2 q=p+.085*(rnd(spin*p*1.9)-.5);
    return max(stones(spin*q,.21),max(stones(transpose(spin)*q+23.,.53),stones(spin*q,1.59)));
}

float detail(vec2 p){
    float f=fb(spin*p*2.)-.5;
    return f*.074+.018*(fb(p*15.)-.5)+pebbles(p);
}

float terrain(vec2 p,float t){
    float y=land(p);
    if(t<72.)y+=detail(p)*(1.-smoothstep(27.,72.,t));
    return y;
}

// Trace the same filtered surface for the camera, refinement and reflection.
// Small steps along crests, larger steps over the open channel. Distant
// rays must not jump a ridge simply because it is far from the observer.
float groundHit(vec3 ro,vec3 d,float end,bool mirror){
    float t=.008,prev=0.;
    float footprint=mirror?max(.005,pixel):(0.00045+min(0.0007,pixel));
    for(int i=0;i<755;i++){
        vec3 p=ro+d*t;
        float top=p.y+t*t*.000000194;
        if(top>60.&&d.y>=0.)break;
        float s=shore(p.xz);
        float y=top-relief(p.xz,s);
        if(t<72.&&y<.55)y-=detail(p.xz)*(1.-smoothstep(27.,72.,t));
        if(y<=0.){
            for(int k=0;k<(mirror?3:7);k++){
                float m=(prev+t)*.5;
                vec3 q=ro+m*d;
                if(q.y+m*m*.000000194<terrain(q.xz,m))t=m;else prev=m;
            }
            return t;
        }
        if(t>=end)break;
        prev=t;
        float stepSize=max((mirror?.012:.005)+t*footprint,y*(s<1.?0.9:0.28));
        if(s<0.&&top>-.1)stepSize=max(stepSize,-s*.42);
        if(i>570)stepSize=max(stepSize,(.01+t*.00019)*float(i-570));
        t=min(end,t+stepSize);
    }
    return end;
}

vec3 fog(vec3 base,vec3 d,float t){
    return mix(haze(d),base,exp(-t*(.00165+.006*rain)));
}

// Resolve roughness down to the pixel footprint. The smaller octaves
// converge to their mean rather than flickering across a moving slope.
float grain(vec2 p,float span){
    float a=.5,f=.492;
    for(int i=0;i<6;i++){
        if(span>=1.)break;
        f+=a*(n(p)-.5)*(1.-smoothstep(.18,1.,span));
        p=2.06*spin*p+3.7;
        a*=.5;
        span*=2.06;
    }
    return f;
}

float energy(float breeze){return .003+.034*square(sat((breeze-.24)*.88));}
float runUp(vec2 p,float t){
    return .46*sin(1.34*t+.76*p.y+.36*p.x)+.29*sin(2.16*t+1.45*p.x-.53*p.y);
}

// A rounded toe, asymmetric instep, separated heel and transverse lugs.
// Local x points toward the outside of either boot. Distances in metres.
float sole(vec2 q){
    float waist=exp(-square(23.*(q.y+.048)));
    vec2 r=abs(q)-vec2(.037+.03*q.y-(.014-.19*q.x)*waist,.13);
    float edge=length(max(r,0.))+min(0.,max(r.x,r.y))-.043;
    float rim=exp(-square((edge-.005)*128.));
    float bar=abs(fract((q.y-.32*abs(q.x))*32.)-.5);
    float lug=smoothstep(.115,.35,bar)*smoothstep(.012,.022,abs(q.y+.051));
    lug=mix(lug,.44,smoothstep(-.014,-.008,edge));
    return .0024*rim-(.0038+.0064*lug)*(1.-smoothstep(-.006,.003,edge));
}

// Reconstruct past swash in half-second slices from the time of contact.
// Accumulated exposure only increases, even after the water retreats.
float wear(vec2 p,float h,float born){
    float age=time-born;
    float left=1.-smoothstep(1.,8.+16.*sat(h*15.),age);
    if(h<.033){
        for(float j=0.;j<8.&&j<age;j+=.5){
            float t=born+j;
            float breeze=.92-.5*cos(.075*t)+.12*(sin(.147*t)+sin(.69*t));
            float wash=energy(breeze)*runUp(p,t);
            left-=.41*sat((age-j)*2.)*smoothstep(-.004,.003,wash-h);
        }
    }
    return max(0.,left);
}

vec3 rock(vec2 p,vec3 d,float t){
    float e=.002+t*pixel*.78;
    vec2 a=vec2(e,0.);
    float h=terrain(p,t);
    float stone=h-land(p);
    float l=terrain(p-a,t),r=terrain(p+a,t),u=terrain(p+a.yx,t),b=terrain(p-a.yx,t);
    float press=0.;
    if(t<14.&&h<.4){
        vec4 boot=vec4(0.);
        float closest=.202;
        for(int i=7;i<71;i++){
            vec4 m=v[i];
            if(m.w==0.)break;
            float dist=length(p-m.xy);
            if(dist<=closest&&abs(m.w)>time){
                closest=dist;
                boot=m;
            }
        }
        if(boot.w!=0.){
            vec2 axis=vec2(sin(boot.z),cos(boot.z));
            mat2 basis=mat2(vec2(axis.y,-axis.x)*sign(boot.w),axis);
            vec2 sand=(rnd(p*145.)-.5)*sat(2.-260.*e);
            vec2 q=(p-boot.xy)*basis+.005*(rnd(p*31.)-.5+sand);
            vec2 x=a*basis,y=a.yx*basis;
            float strength=wear(p,h,abs(boot.w)-24.)*(1.-smoothstep(.22,.4,h))
                *(1.-smoothstep(.001,.009,pebbles(p)))*(1.-smoothstep(6.,14.,t));
            strength*=1.+.62*sand.x+.4*(n(p*58.)-.5);
            float indent=sole(q)*strength;
            h+=indent;
            l+=sole(q-x)*strength;
            r+=sole(q+x)*strength;
            u+=sole(q+y)*strength;
            b+=sole(q-y)*strength;
            press=min(.92,-indent*76.);
        }
    }
    vec3 normal=normalize(vec3(l-r,2.*e,b-u));
    float occ=clamp(.83+(4.*h-l-r-u-b)*.28/e,.34,1.);
    float shadow=1.;
    for(float j=.05;j<25.;j*=2.2){
        float y=terrain(p+sun.xz*j,t);
        occ*=1.-.29*sat((y-h)/j);
        shadow=min(shadow,sat(.7+3.*((h-y)/j+sun.y)));
    }
    shadow*=.53+.47*smoothstep(.26,.72,n(p*.019+time*.026));
    float wet=max(rain*.76,1.-smoothstep(.025,.13+wind*.035,h));
    float pebble=smoothstep(.004,.029,stone);
    float span=t*pixel/max(.18,abs(dot(normal,d)));
    float f=grain(p*.39+11.,span*.39)+.52*grain(p*7.,span*7.)+.3*grain(p*86.,span*86.);
    vec3 albedo=mix(vec3(.32,.135,.053),vec3(.246,.174,.132),pebble);
    albedo*=1.-press*.74;
    albedo*=square(f)*(.93-.44*wet)*(.77+.59*n(p*1.4));
    vec3 halfVec=normalize(sun-d);
    float spec=pow(sat(dot(normal,halfVec)),16.+88.*wet);
    float diffuse=sat(dot(normal,sun));
    vec3 ambient=vec3(.36,.42,.53)*occ*(.68+.32*normal.y);
    return fog((ambient*albedo+(albedo*diffuse*1.6+vec3(1.,.64,.31)*spec*(.02+wet*.48))*shadow*(1.-.86*cloud))*(1.-.53*cloud),d,t);
}

// A short, directional spectrum. In the shallows, keep each incident
// frequency fixed. For u=sqrt(tanh(k0*h)), k ~= k0/u. Integrate k-k0
// across a 1:10 beach, instead of multiplying time by a varying speed.
float amplitude=energy(wind);
float wave(vec2 p,float span){
    // Use the low-frequency bathymetry beneath the pebbles. Round the
    // last centimetre so the normal remains continuous across the wet edge.
    float bed=-.102*shore(p);
    float h=.5*(bed+sqrt(bed*bed+.0004));
    float depth=sqrt(h*h+.000144);
    float w=0.,k=1.63,a=.76;
    for(int i=0;i<8;i++){
        float j=float(i);
        float theta=.39+.91*sin(2.4*j+.36);
        float phase=k*dot(p,vec2(sin(theta),cos(theta)))+sqrt(1.35*k)*time+j*j;
        float u=sqrt(tanh(k*depth));
        float shoal=1.;
        if(k*h<5.){
            phase+=9.8*(atan(u)+log((1.+u)/sqrt(1.+u*u))-1.131972);
            float x=2.*k*depth/u;
            shoal=inversesqrt(u*(1.+x/sinh(x)));
        }
        float y=sin(phase);
        // Higher, shorter crests, longer troughs. Filter unresolved waves.
        w+=a*shoal*(y+.21*(1.-u)*(2.*y*y-1.))/(1.+square(.38*span*k/u));
        a*=.68;
        k*=1.53;
    }
    float shortWave=fb(spin*p*vec2(6.,12.)+vec2(.65,1.65)*time)-.5;
    w+=.17*shortWave/(1.+square(32.*span));
    // Depth-limited breaking and the longer run-up left on the wet slope.
    float run=runUp(p,time);
    float limit=.34*h*smoothstep(0.,.02,h);
    float crest=amplitude*w;
    return crest*limit*inversesqrt(square(limit)+square(1.35*amplitude))
         +amplitude*run*exp(-h*13.);
}

// Work only inside the possible wave envelope. A bounded bracket prevents
// the grazing-ray fixed point from jumping between different wave crests.
float surfaceHit(vec3 ro,vec3 d,float t,float span){
    if(t>650.)return t;
    float width=2.55*amplitude/(-d.y*(1.+square(.48*span)));
    float lo=t-width,hi=t+width;
    for(int i=0;i<7;i++){
        float mid=.5*(lo+hi);
        vec3 p=ro+d*mid;
        if(p.y+mid*mid*.000000194>wave(p.xz,span))lo=mid;
        else hi=mid;
    }
    return .5*(lo+hi);
}

float drops(vec2 p){
    float sum=0.;
    p*=1.9;
    for(int i=0;i<3;i++){
        vec2 cell=floor(p);
        float clock=time*(.94+.16*float(i))+n(cell);
        vec2 r=rnd(cell+floor(clock)*vec2(31.,61.));
        float t=fract(clock);
        float x=length(fract(p)-.5+(r-.5)*.57)-t*.217;
        sum+=sin(129.*x)*exp(-abs(x)*34.)*(1.-t);
        p=spin*p*1.17+16.7;
    }
    return sum;
}

vec3 sea(vec3 ro,vec3 d,float t,float span){
    vec3 p=ro+t*d;
    float e=.003+t*pixel*.57;
    vec2 x=vec2(e,0.);
    vec2 slope=vec2(wave(p.xz-x,span)-wave(p.xz+x,span),wave(p.xz-x.yx,span)-wave(p.xz+x.yx,span));
    if(rain>0.&&t<25.)slope+=rain*(1.-smoothstep(5.,25.,t))*.003*vec2(drops(p.xz-x)-drops(p.xz+x),drops(p.xz-x.yx)-drops(p.xz+x.yx));
    vec3 normal=normalize(vec3(slope.x,2.*e,slope.y));
    vec3 rd=reflect(d,normal);
    rd.y=abs(rd.y);
    vec3 color;
    float hit=groundHit(p+zenith*.012,rd,970.,true);
    if(hit<970.){
        vec2 q=p.xz+rd.xz*hit;
        float e=.025+hit*.012;
        float light=sat(.25+(land(q)-land(q+sun.xz*e))/e);
        color=fog(vec3(.155,.076,.038)*(.25+light)*(.48+fb(q*2.))*(1.-cloud*.6),rd,hit);
    }else color=sky(rd,true);
    float fr=.021+.979*pow(1.-sat(dot(-d,normal)),6.);
    color*=1.-.14*rain;
    if(rain>0.&&t<15.)color+=rain*.85*abs(drops(p.xz))*(1.-smoothstep(0.,15.,t));
    vec3 base=vec3(.009,.014,.019)*(1.-.6*cloud);
    float depth=max(0.,p.y+t*t*.000000194-terrain(p.xz,t));
    color*=.55+.45*smoothstep(0.,.072,depth);
    color=mix(color,haze(d),.87*cloud*smoothstep(13.,76.,t));
    base+=vec3(.091,.044,.017)*exp(-depth*8.)*(.28+fb(p.xz*4.));
    return fog(mix(base,color,fr),d,t);
}

// Sparse droplets sampled at unrelated distances along the ray. They fall
// through world space, so looking down never stretches a cylindrical seam.
float shower(vec3 eye,vec3 d,float limit){
    float sum=0.;
    for(int i=0;i<13;i++){
        float j=float(i);
        float t=1.18+j*(.36+.065*j);
        if(t>limit)break;
        vec3 q=eye+t*d;
        q.xz=mat2(cos(j*2.4),sin(j*2.4),-sin(j*2.4),cos(j*2.4))*(q.xz+q.y*vec2(.16,.052));
        q.y+=time*(1.21+.62*fract(j*.7549));
        q*=vec3(15.,3.6,15.)/(.71+.09*t);
        vec3 id=floor(q);
        vec2 a=rnd(id.xy+id.z*vec2(43.,73.)+j*19.);
        vec2 b=rnd(id.yz+id.x*vec2(61.,31.)-j*39.);
        vec3 delta=fract(q)-.16-.68*vec3(a.x,b.x,a.y);
        float width=.036+min(.086,t*pixel*9.);
        float drop=sat(1.-length(delta.xz)/width)*sat(1.-abs(delta.y)*6.4);
        sum+=drop*b.y*.046/width;
    }
    return sum;
}

void main(){
    if(v[0].z<0.){
        vec2 tile=v[0].xy+(gl_FragCoord.xy-64.5)/8.;
        color=unpackUnorm4x8(uint(int(round(512.*land(tile)))));
        return;
    }
    vec2 uv=(gl_FragCoord.xy-v[5].xy*.5)*pixel;
    float a=v[1].x,b=v[1].y;
    // Vertical motion twice per stride, weight transfer once per stride.
    // Keep the telephoto sight stabilised.
    vec4 step=v[6];
    float beat=3.14159*step.x;
    float sway=step.y*step.z*.29*sin(beat+.33);
    float bob=-.026*step.z*cos(2.*beat-.46)-.14*step.w*sin(3.14159*step.w);
    uv+=vec2(-uv.y,uv.x)*(.16*sway*v[1].z);
    if(v[5].z<0.){a+=3.14159;b=-.82;sway=-sway;}
    if(v[5].z>0.){
        a=atan(v[2].x,v[2].z);
        b=.011;
    }
    vec3 front=vec3(sin(a),0.,cos(a));
    vec3 d=normalize(front*(cos(b)-uv.y*sin(b))+zenith*(sin(b)+uv.y*cos(b))+vec3(front.z,0.,-front.x)*uv.x);
    vec2 pos=v[0].xy;
    vec3 ro=vec3(pos.x,v[0].z+bob+max(0.,land(pos)+.24*detail(pos)),pos.y);
    ro.xz+=sway*vec2(front.z,-front.x);
    float disc=d.y*d.y-ro.y*.000000777;
    float end=d.y<0.&&disc>0.?2.*ro.y/(-d.y+sqrt(disc)):50000.;
    float span=end*pixel/max(.018,-d.y);
    end=surfaceHit(ro,d,end,span);
    float stop=min(4000.,end);
    float hit=groundHit(ro,d,stop,false);
    vec3 p=ro+hit*d;
    vec3 c;
    if(hit<stop)
        c=rock(p.xz,d,hit);
    else if(end<50000.)c=end<4000.?sea(ro,d,end,span):haze(d);
    else c=sky(d,false);
    if(rain>0.)c+=rain*shower(ro,d,min(end,hit))*vec3(.52,.44,.35);
    c*=max(.39,1.-.64*dot(uv,uv));
    c=mix(c,vec3(dot(c,vec3(.31,.56,.13))),.41*cloud);
    c=sqrt(1.-exp(-max(c,vec3(0.))));
    c+=vec3(-.008,.012,.041)*pow(1.-c.r,3.);
    color=vec4(c+.018*(n(gl_FragCoord.xy)-.5),1.);
}
