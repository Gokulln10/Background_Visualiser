#include <metal_stdlib>
using namespace metal;

struct Frame {
    float4 view;   // width, height, scene time, scene
    float4 sound;  // bass, mids, highs, onset
    float4 accents; // mid and high transients, seconds since kick, wave strength
    float4 motion;  // visual intensity, post-kick contraction
    float4 a, b, c, d;
};

vertex float4 fullScreen(uint i [[vertex_id]]) {
    return float4(i == 1 ? 3.0 : -1.0, i == 2 ? 3.0 : -1.0, 0, 1);
}

constant float pi = 3.14159265;
constant float tau = 6.28318530718;
float hash(float2 p) {
    float3 p3 = fract(p.xyx * float3(.1031,.1030,.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float noise(float2 p) {
    float2 i = floor(p), f = fract(p);
    f = f*f*(3.-2.*f);
    return mix(mix(hash(i), hash(i+float2(1,0)), f.x),
               mix(hash(i+float2(0,1)), hash(i+1.), f.x), f.y);
}

float2 turn(float2 p, float a) {
    float c = cos(a), s = sin(a);
    return float2(c*p.x-s*p.y, s*p.x+c*p.y);
}

float3 paletteAt(constant Frame &f, float u) {
    float x = saturate(u)*3.;
    return mix(mix(f.a.rgb, f.b.rgb, saturate(x)), mix(f.c.rgb, f.d.rgb, saturate(x-2.)), saturate(x-1.));
}

float3 ramp(constant Frame &f, float u) {
    // Bend the palette on attacks, including for monochrome palettes.
    float shift = .18*f.sound.w - .12*f.accents.x + .08*f.accents.y;
    return paletteAt(f,u + shift);
}

float specks(float2 uv, float t) {
    float2 grid = floor(uv);
    float seed = hash(grid);
    float2 q = fract(uv) - .12 - .76 * float2(hash(grid+51.),hash(grid-71.));
    float r = length(q);
    float w = max(fwidth(uv.x), .008);
    return smoothstep(.58, 1., seed) * (.6 + .4*sin(t + seed*530.)) *
        (1. - smoothstep(.0, .044+w, r) + .17*exp(-14.*r));
}

float bandAt(constant float *bands, float u) {
    float index = saturate(u)*63.;
    int i = int(index);
    return mix(bands[i],bands[min(63,i+1)],fract(index));
}

float bell(float x) { return exp(-x*x); }

// Broaden narrow spectral peaks so neighbouring contours and petals
// deform together rather than breaking into 64 separate strips.
float smoothNote(constant float *bands, float u, float gain) {
    float level = .5*bandAt(bands,u)+.25*(bandAt(bands,u-.025)+bandAt(bands,u+.025));
    return tanh(level*gain);
}

float3 silk(float2 p, float t, float4 s, constant Frame &f, constant float *bands) {
    float3 col = float3(.014,.014,.045);
    float2 q = turn(p, -.24 + .09*sin(.23*t));
    q /= 1. + .19*s.w + .049*s.x;
    q.y /= 1. - .125*f.motion.y;
    float note = bandAt(bands,.5 + .64*q.x) * f.motion.x;
    q.y += .029*note*cos(q.x*11. - t*2.) + .035*f.accents.x*sin(q.x*7.+t);
    float x = q.x;
    float u = .5 + .62*x + .15*sin(.67*t + q.y*3.);
    float3 ink = ramp(f, u);
    col += .25*ink*exp(-5.*length(q*float2(.45,1.)));
    for (int i = 0; i < 5; ++i) {
        float k = float(i);
        float phase = .47*t + k*1.23 + .32*s.y + .18*f.accents.x;
        float wave = sin(4.3*x+phase);
        float bend = .093*cos(x*6.-phase*.6) + (.12 + .057*s.x + .055*s.w)*wave;
        float center = bend + (.052+.050*s.y+.023*s.z)*sin(x*8.+k*.87+t*.5) + (k-2.)*.048;
        float width = .115 + .09*cos(x*4.1+phase*1.3) + .019*s.x + .03*s.w + .018*note;
        float v = (q.y-center)/width;
        float edge = abs(abs(v)-1.);
        float aa = max(.002, fwidth(v));
        float inside = 1. - smoothstep(1.-aa,1.+aa,abs(v));
        float lines = .5+.5*cos(96.*v + 3.*sin(12.*v+phase)+12.*x);
        lines *= 1.-smoothstep(.012,.043,aa);
        float sheen = pow(saturate(.5+.5*cos(5.*v+phase+4.*x)),4.);
        float3 dye = ramp(f, u + .16*sin(k*2. + .6*t) + .11*v);
        float rim = exp(-edge*30.) + .38*exp(-edge*6.);
        float density = inside*(.06 + .2*sheen + (.05+.12*s.z+.14*f.accents.y)*lines + .19*pow(abs(v),4.));
        col *= 1.-.40*inside;
        col += dye*(density + .29*rim + .095*exp(-2.*abs(v)));
        col += .17*exp(-edge*80.)*float3(.9,.76,1.);
    }
    col += (.47 + 1.35*s.z + 1.7*f.accents.y) * specks(p*26. + t*.12, t) * (ink + .26);
    return col * (1.14 + .14*s.y + .10*s.w);
}

float3 stars(float2 p, float t, float4 s, constant Frame &f) {
    float3 col = float3(.008,.015,.04);
    p /= 1. + .084*s.w + .014*s.y;
    float r = length(p);
    float haze = noise(p*3.+.13*t)+.53*noise(p*9.-.18*t)+.23*noise(p*24.);
    col += ramp(f,.35+.4*p.x)*pow(haze,3.)*(.21+.27*s.y+.21*f.accents.x)*exp(-2.*abs(p.y-p.x*.55));
    for (int i=0; i<9; ++i) {
        float k = float(i);
        float z = fract(k/9.-t*.115);
        float2 uv = turn(p, t*.035 + k) * (z*26.+1.4) + 17.*k;
        float2 cell = floor(uv);
        float rnd = hash(cell);
        float2 local = fract(uv) - .12 - .76*float2(hash(cell+14.),hash(cell-23.));
        float2 axis = p / max(.0001,r);
        axis = turn(axis,t*.035+k);
        // Let sustained notes keep the stars in motion without filling the
        // space between kicks with long trails.
        float trail = (.06*f.accents.x + .026*s.x) * max(.08, 1.-f.motion.y);
        float streak = min(.32, r*(.57*s.w + trail));
        float d = length(local - axis * clamp(dot(local,axis), -streak, streak));
        float size = (.006 + .029*rnd) * (1. + s.x*.31+f.accents.y*.41-.11*f.motion.y);
        float lum = exp(-d*d/(size*size)) + .15*exp(-d/(size*3.));
        float shine = .73 + .27*sin(60.*rnd+t*3.);
        float depth = smoothstep(0.,.16,z)*(1.-smoothstep(.35,1.,z));
        col += (.33 + ramp(f,rnd))*lum*shine*depth*(1.+s.z+f.accents.y*.55);
    }
    col += f.b.rgb*(.35+.36*s.y)*exp(-9.*r) + exp(-60.*r/(1.+2.5*s.w+f.accents.x));
    return col;
}

float3 kaleidoscope(float2 p, float t, float4 s, constant Frame &f, constant float *bands) {
    float a = atan2(p.y,p.x) + .11*t + .083*f.accents.x+.09*s.y;
    float r = length(p)/(1.+.075*s.x+.26*s.w+.04*s.z-.068*f.motion.y);
    float sector = pi/6.;
    a = abs(fract(a/sector + .5) - .5)*sector;
    float note = bandAt(bands,saturate(r*1.85)) * f.motion.x;
    float2 q = (r+.017*note)*float2(cos(a),sin(a));
    float3 col = float3(.02,.009,.055);
    for (int i=0; i<5; ++i) {
        float k = float(i);
        q = abs(turn(q, .38*sin(.27*t+k)+.27*k) - float2(.17,.04));
        float d = abs(length(q)-.14-.026*cos(31.*q.x + .7*t + k)-s.y*.032-.015*f.accents.y);
        float3 tint = ramp(f,.5+.5*sin(k*1.8+r*8.-t*.37));
        col += tint*(.38*exp(-d*146.) + .095*exp(-d*32.));
        col += (.47+.46*s.z+.4*f.accents.y)*exp(-d*690.)*(tint+.33);
        q *= 1.26;
    }
    return col*(1.+.23*s.w);
}

float3 spectrum(float2 uv, float t, float4 s, constant Frame &f, constant float *bands) {
    float x = (uv.x-.5)*1.27+.5;
    float wave = f.accents.w * exp(-23.*abs(abs((floor(x*64.)+.5)/64.-.5) - f.accents.z*1.5));
    float y = uv.y-.41+.033*s.w-.017*f.motion.y;
    float3 col = float3(.018,.018,.049);
    float3 tint = ramp(f,x+.04*sin(t));
    col += tint*.15*exp(-6.*abs(y));
    float fi = x*64.;
    int i = clamp(int(floor(fi)),0,63);
    float base = .016 + .075*pow(.5+.5*sin(float(i)*.45),2.) * (.28+.72*hash(float2(i,16)));
    float response = f.motion.x * bands[i];
    float lift = .075*wave + .071*s.w + .021*f.accents.x + .015*f.accents.y;
    float h = min(.55,base + lift + (.39+.064*s.w)*tanh(1.32*response));
    h *= 1. - .47*f.motion.y;
    float dx = abs(fract(fi)-.5);
    float dy = y < 0. ? -y*1.45 : y;
    float dist = length(float2(max(0.,dx-.26)*.021,max(0.,dy-h)));
    float mask = smoothstep(-.05,.01,x)*(1.-smoothstep(.99,1.05,x));
    float glow = exp(-dist*48.)*mask;
    float bar = (1.-smoothstep(.001,.0027,dist)) * step(0.,x)*step(x,1.);
    float alpha = y<0. ? .36*exp(-dy*9.) : 1.;
    col += alpha*(tint+.07)*(.35*glow + .81*bar);
    col += bar*alpha*pow(saturate(dy/h),4.)*(.29+.2*s.z);
    col += tint*(.58+.48*s.w+.8*wave)*exp(-390.*abs(y))*mask;
    return col;
}

float3 horizon(float2 p, float t, float4 s, constant Frame &f, constant float *bands) {
    float horizon = -.095-.028*s.w;
    float y = p.y - horizon;
    float3 col = float3(.014,.01,.065);
    col += f.b.rgb*.56*exp(-4.*abs(y));
    col += f.c.rgb*.68*exp(-6.*length(float2(p.x*.69,y)));
    col += specks(p*32., t)*(.36 + 1.07*s.z + 1.7*f.accents.y);
    float size = .179+.024*s.x+.062*s.w+.012*s.y-.040*f.motion.y;
    float sun = length(float2(p.x,y-.155-.016*s.x)) - size;
    float stripe = fract(y*36.-.18*t-.58*s.y-.29*f.accents.y);
    float disc = 1.-smoothstep(.0,.002,sun);
    float gap = max(0., .56-2.25*y);
    float aa = max(.015, fwidth(y)*18.);
    float cut = mix(1.,smoothstep(-aa,aa,abs(stripe-.5)-.5*gap),smoothstep(0.,.09,gap));
    col += f.c.rgb*.4*exp(-14.*abs(sun));
    col = mix(col, mix(f.c.rgb,f.d.rgb,saturate(3.6*y))+.12, disc*cut);
    for (int i=0;i<3;++i) {
        float k = float(i);
        float x = p.x*6. + k*28. + .15*t;
        float terrain = noise(float2(x,3.)) + .4*noise(float2(x*3.,2.)) + .15*noise(float2(x*11.,6.));
        float note = bandAt(bands,.5+p.x*.6)*f.motion.x;
        float height = (.2-.038*k+s.y*.06+f.accents.x*.04)*terrain;
        height = (height+.089*note)*smoothstep(.025,.57,abs(p.x)) + .02-.012*k;
        float3 mountain = f.b.rgb*(.24-k*.09)+float3(.021,.008,.056);
        col = mix(col,mountain,1.-smoothstep(height,height+.002,y));
        col += f.c.rgb*.6*exp(-480.*abs(y-height));
    }
    if (y < 0.) {
        float z = 1./(.004-y);
        float2 uv = float2(p.x*z*(1.72-.16*s.w+.19*f.motion.y),.54*z+t*1.32+.18*s.y);
        float2 line = abs(fract(uv-.5)-.5)/max(fwidth(uv),float2(.0001));
        float grid = 1.-smoothstep(.24,1.38,min(line.x,line.y));
        col = float3(.022,.012,.06) + f.b.rgb*.27*exp(10.*y);
        col += f.a.rgb*grid*(.55+.65*s.w+.4*f.accents.y)*smoothstep(.025,.17,-y);
        col += f.c.rgb*exp(-abs(p.x)*10.)*(.19+.21*grid)*exp(3.*y);
    }
    return col + f.c.rgb*exp(-220.*abs(y));
}

float3 eclipse(float2 p, float t, float4 s, constant Frame &f, constant float *bands) {
    float3 col = float3(.01,.014,.045);
    float r = length(p);
    float a = atan2(p.y,p.x);
    float note = bandAt(bands,abs(a)/pi) * f.motion.x;
    float radius = .183 + .027*s.x + .071*s.w + .019*note - .032*f.motion.y;
    float d = r - radius;
    float2 dir = p/max(r,.001);
    float3 hue = ramp(f, .5+.43*cos(a+.31*t));
    float2 warped = turn(p,-.66*t + (1.15+.08*s.y+.06*f.accents.x)/(.15+r));
    float cloud = noise(warped*8.) + .5*noise(warped*23.) + .28*noise(warped*64.);
    col += hue*pow(cloud,3.)*.52*exp(-8.*abs(d));
    col += specks(24.*p + dir*.45/max(r,.05),t)*(.52+1.15*s.z+1.6*f.accents.y);
    for (int i=0; i<4; ++i) {
        float k = float(i);
        float l = d - .008*k - (.005+.018*s.y+.019*f.accents.x)*sin(5.*a + t + k) - .009*sin(3.*a-t*.5+k);
        float intensity = .56+.43*sin(3.*a+k*1.43+t*1.42);
        col += (.3+hue) * intensity * (exp(-abs(l)*530.)+.24*exp(-abs(l)*94.));
    }
    col += hue*(.48+.35*s.w)*exp(-22.*abs(d));
    col *= smoothstep(-.016,.006,d);
    col += (hue+.52)*exp(-abs(d)*430.);
    return col;
}

fragment float4 visual(float4 pos [[position]], constant Frame &f [[buffer(0)]],
                       constant float *bands [[buffer(1)]]) {
    float2 uv = float2(pos.x/f.view.x,1.-pos.y/f.view.y);
    float2 p = (uv-.5)*f.view.xy/min(f.view.x,f.view.y);
    float t = f.view.z;
    // The front travels in real seconds. Changes in playback energy cannot
    // make an existing wave run backwards or stall halfway across the view.
    float r = length(p);
    float4 s = f.sound;
    float4 hits = f.accents;
    float front = r - (.135 + 2.1*hits.z);
    float wave = hits.w*exp(-27.*abs(front));
    float impact = s.w + .63*hits.x + .37*hits.y;
    float scale = 1.+.036*s.y+.023*s.z+.046*hits.x+.027*hits.y-.115*f.motion.y;
    float2 original = p;
    p *= (1.-.082*wave)/scale;
    float3 col;
    switch (int(f.view.w)) {
        case 1: col = stars(p,t,f.sound,f); break;
        case 2: col = kaleidoscope(p,t,f.sound,f,bands); break;
        case 3: col = spectrum(uv,t,f.sound,f,bands); break;
        case 4: col = horizon(p,t,f.sound,f,bands); break;
        case 5: col = eclipse(p,t,f.sound,f,bands); break;
        default: col = silk(p,t,f.sound,f,bands);
    }
    float3 accent = ramp(f, .46 + .34*sin(3.*r - t*.47 + s.y));
    // Brief, localised flares, with denser sparks on the moving wavefront.
    float sparks = specks(original * 18. + .07*t,t);
    col += accent * (.18*wave + .15*hits.w*exp(-190.*abs(front)));
    col += (accent+.42)*sparks*(1.85*wave+.61*impact+.64*hits.y);
    col *= 1. + .105*impact - .14*f.motion.y;
    col *= 1. - .48*smoothstep(.2,.72,length(uv-.5));
    col += (hash(pos.xy)-.5)*.022;
    return float4(col,1);
}
