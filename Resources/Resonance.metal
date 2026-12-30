// Resonance. The sculpture faces an orthographic camera. Dimensions are in
// viewport heights, with the centre of the face just above the origin.
constant float2 reliefSize = float2(1.32, 1.10);
constant float2 reliefOrigin = float2(.66, .64);

float bump(float u, float v) {
    return exp(-(u*u + v*v));
}

float sqr(float v) { return v*v; }

float2 bust(float2 p) {
    // Round the symmetry plane to avoid a seam in the reflected highlights.
    float x = sqrt(p.x*p.x+.000022), y = p.y;
    float dome = max(0., y-.128) / .218;
    float chin = max(0., -.208-y) / .108;
    float width = .219 - .060*smoothstep(.055,.270,-y)
                        - .010*bump((y-.048)/.07,0.) + .005*bump((y+.029)/.039,0.);
    float u = x/width;
    float oval = 1. - sqr(u) - sqr(dome) - sqr(chin);
    float edge = .09*oval;
    // A broad forehead rolls away towards the temples. Round off the jaw
    // without pulling the chin as far back as the sides of the head.
    float plane = .056 + .029*smoothstep(.12,.25,-y);
    float z = plane + (.151-.041*smoothstep(.085,.29,-y))*sqrt(max(.0001,oval));
    z += .015*bump((x-.13)/.069, (y+.049)/.078);
    z -= .012*bump((x-.152)/.054, (y+.132)/.061);

    // Supraorbital ridge, recessed sockets, closed lids and lower eyelids.
    float eye = (x-.087)/.062;
    float lid = y-.005-.006*eye-.008*eye*eye;
    z += .020*bump(eye*.79, (y-.057+.017*eye*eye)/.032);
    z -= .029*bump(eye*.83, (y-.015)/.048);
    z += .017*bump(eye, (lid-.007)/.025);
    z -= .0026*bump(eye*1.16, lid/.0046);
    z += .004*bump(eye, (lid+.007)/.009);
    z += .009*bump((x-.107)/.067, (y+.045)/.035);

    // Nasal bridge, tip, wings and nostrils.
    z += .040*bump(x/.032, (y+.034)/.086);
    z += .045*bump(x/.033, (y+.078)/.027);
    z += .022*bump((x-.035)/.018,(y+.089)/.017);
    z -= .009*bump((x-.026)/.013,(y+.098-.17*x)/.006);
    z += .009*bump(x/.010, (y+.102)/.013);
    z -= .005*bump((x-.053)/.009, (y+.093)/.023);

    // A shallow philtrum and two separately curved lip surfaces.
    z += .017*bump(x/.105, (y+.157)/.073);
    z += .0035*bump((x-.010)/.007, (y+.134)/.023);
    float mouth = y+.175 + .003*bump(x/.016,0.) - .003*bump((x-.028)/.020,0.);
    z += .010*bump(x/.062,(mouth-.010)/.012);
    z += .012*bump(x/.052,(mouth+.014)/.014);
    z -= .004*bump(x/.063,mouth/.0035);
    z -= .0025*bump((x-.073)/.015,(mouth+.003)/.011);
    z -= .005*bump(x/.041,(y+.212)/.012);
    z += .027*bump(x/.080,(y+.256)/.044);

    // Helix and concha sit behind the jaw. Smoothly extend the shoulder
    // contour into the neck, with paired tendons visible below the chin.
    float2 ear = float2((x-.224-.11*(y+.042))/.031,(y+.042)/.078);
    float auricle = 1.-dot(ear,ear);
    float ez = .018 + .04*sqrt(max(.0001,auricle))
             + .009*bump((auricle-.28)/.19,0.) - .022*bump(ear.x/.5,ear.y/.61);
    ez += .007*bump((ear.x-.23)/.24,(ear.y+.22)/.57);
    float shoulder = .163 + .423*smoothstep(.31,.565,-y);
    float side = 1. - sqr(x/shoulder);
    float nz = -.072 + .166*sqrt(max(.0001,side));
    nz += .024*bump((x-.142-.43*(y+.24))/.032,(y+.33)/.18);
    nz += .009*bump(x/.038,(y+.386)/.046);
    nz += .014*bump((y+.477-.028*cos(x*14.))/.026,(x-.21)/.23);
    float neck = min(.08*side, -.11-y);

    float distance = max(edge,max(.015*auricle,neck));
    if (edge < 0.) {
        z = auricle >= 0. ? ez : nz;
        if (neck < 0. && auricle < 0.) z = .0;
    }
    return float2(z,distance);
}

kernel void sculptResonance(texture2d<half, access::write> surface [[texture(0)]],
                            uint2 pixel [[thread_position_in_grid]]) {
    float2 step = reliefSize/float2(surface.get_width(),surface.get_height());
    float2 p = (float2(pixel)+.5)*step-reliefOrigin;
    float2 body = bust(p);
    float3 n = float3(0,0,1);
    if (body.y > -.002) {
        float2 dx = float2(step.x,0), dy = float2(0,step.y);
        n = normalize(float3(bust(p-dx).x-bust(p+dx).x,
                             bust(p-dy).x-bust(p+dy).x,2.*step.x));
    }
    // Store the two normal components, depth, and signed silhouette.
    surface.write(half4(half2(n.xy),half2(body)),pixel);
}

// A thin-film spectrum shows through the selected scene colours.
float3 film(float hue) {
    return .51 + .49*cos(tau*(hue+float3(0.,-.3333,.3333)));
}

// The logarithm makes each streak stretch and accelerate towards the viewer.
// Integrate the narrow cores over a pixel so they survive small window sizes.
float3 streaks(float angle, float depth, float count, float pixel, float seed, float hue) {
    float column = fract(angle)*count;
    float key = floor(column);
    float offset = hash(float2(key,seed));
    float value = hash(float2(key+47.,seed+91.));
    float phase = fract(depth + offset*4.);
    float along = smoothstep(.11+.28*value,.61,phase)*(1.-smoothstep(.63,.94,phase));
    float across = fract(column)-.5-.57*(value-.5);
    float width = .018+.047*offset;
    float aa = width + pixel*count*.53;
    float core = exp(-sqr(across/aa))*width/aa;
    float scatter = .21*exp(-sqr(across/.28));
    float3 tint = film(hue+offset*7.+.24*phase+.38*across);
    return (core*(.6+1.55*tint)+scatter*tint) * along * (.26+value*1.8);
}

float3 tunnel(float2 p, float t, float wave, constant Frame &f, constant float *bands) {
    float4 s = f.sound, h = f.accents;
    float r = max(length(p),.001);
    float a = atan2(p.y,p.x+1e-7)/tau+.5;
    float pixel = 1./(f.view.y*tau*r);
    float note = bandAt(bands,abs(2.*a-1.))*f.motion.x;
    float bass = s.x*.55+s.w;
    float shimmer = s.z+.8*h.y;
    float phase = log(r)-t*.72-.12*s.w+.065*f.motion.y;
    float hue = t*.087 + .17*s.y;
    float3 tint = ramp(f,.46+.41*cos(5.*tau*a-t*.38));
    float3 col = float3(.009,.009,.015) + tint*(.013+.064*note);
    float3 rays = streaks(a, phase*1.16, 183.,pixel,1.,hue)
                + streaks(a, phase*1.71, 317.,pixel,3.,hue)
                + streaks(a, phase*.74, 91.,pixel,9.,hue);
    col += rays*(.052+.61*shimmer+.27*bass+.27*note+wave)*(.66+.4*tint);

    // Staggered segments on expanding rings. Each sector samples the spectrum.
    float cell = a*116.;
    float radial = phase*2.95+.17*note+.22*hash(float2(floor(cell),8.));
    float d = fract(radial);
    float edge = smoothstep(.02,.096,d)*(1.-smoothstep(.35,.96,d));
    float3 glass = film(hue + .71*d+.14*sin(floor(cell)*.65)+.2*radial);
    float lane = smoothstep(.04,.16,abs(fract(cell)-.5));
    col += (.35+.65*lane)*edge*(glass*.84+tint*.16)*(.014+.24*s.x+.65*s.w+.13*note+wave);
    float haze = .5 + .5*cos(phase*8. + sin(14.*tau*a)*.53);
    col += (.18+.36*tint+.32*glass)*haze*(.024+.17*s.y+.22*s.w);
    col += (.38+.62*tint)*wave*(.16+.45*lane);
    return col;
}

float3 chrome(float2 p, float4 g, float t, float angle, float wave, constant Frame &f) {
    float4 s = f.sound, h = f.accents;
    float3 n = float3(g.xy,sqrt(saturate(1.-dot(g.xy,g.xy))));
    float3 ray = reflect(float3(0,0,-1),n);
    float2 light = turn(ray.xy, angle);
    float mid = s.y+.78*h.x;
    float energy = .35*s.x+.42*mid+.23*s.z+.45*s.w;
    float3 cool = ramp(f,.15+.59*ray.y);
    float3 gold = float3(1.,.69,.33);
    float3 silver = float3(.87,.94,1.);
    float3 tint = mix(cool,film(g.z*4.+.24*n.z+.06*t+.1*s.y),.48);
    float fresnel = sqr(1.-n.z);
    float3 metal = (.24+.76*saturate(n.y+.42))*(silver*.078+.18*tint);
    metal += (.1+.19*energy)*(.3+.7*n.z)*tint;
    // Object-space reflections of moving light panels and a narrow overhead strip.
    float sweep = .74*cos(.45*t+.64);
    float key = bump((light.x-sweep)/.31,(light.y-.25)/.69);
    float strip = bump((light.x-sweep*1.07)/.105,(light.y-.2)/.58);
    float rim = bump((light.x+sweep*1.23)/.14,(light.y+.15)/.77);
    float crown = bump((ray.y-.78)/.17,(ray.z+.42)/.55);
    metal += (gold*key + (silver+.28*gold)*strip)*(.48+1.26*mid+.74*s.w);
    metal += (.43*silver+.54*cool)*(.36*rim+.46*crown)*(.75+s.z+h.y);
    metal += fresnel*(.24+.84*energy)*(.46*gold+.92*film(1.2*n.z+.075*t));
    metal += bump((p.y-.327)/.013, (p.x+.036)/.087)*(.45+.97*s.z)*(silver+.26*gold);
    float reflectance = 5.2*g.z + 1.7*n.z + .13*t;
    metal += film(reflectance+.37*ray.y)*(.02+.14*energy+.12*wave);
    // The forehead picks up concentric echoes of the tunnel.
    float arch = length(float2(p.x,max(0.,p.y-.129)))+.043*(1.-n.z);
    metal += smoothstep(.032,.18,p.y)*(.03+.22*s.x+.41*s.w)*
             film(9.*arch-.74*t)*(.44+.56*n.z);
    return metal;
}

fragment float4 resonance(float4 pos [[position]], constant Frame &f [[buffer(0)]],
                          constant float *bands [[buffer(1)]], texture2d<float> surface [[texture(0)]]) {
    float t = f.view.z;
    float4 s = f.sound, h = f.accents;
    float2 p = (float2(pos.x,f.view.y-pos.y)-.5*f.view.xy)/f.view.y;
    float2 q = p/(1.+.018*s.w-.012*f.motion.y);
    constexpr sampler linearSampler(coord::normalized,filter::linear,address::clamp_to_edge);
    float2 uv = (q+reliefOrigin)/reliefSize;
    float4 g = surface.sample(linearSampler,uv);
    float aa = max(.0011,.8*fwidth(g.w));
    float mask = smoothstep(-aa,aa,g.w);
    float r = length(p);
    float wave = h.w*exp(-sqr((r-.175-2.7*h.z)/.054));
    float angle = .69*sin(t*.76)+.32*cos(t*.38)+.13*h.x;
    float3 bg = tunnel(p,t,wave,f,bands);
    float3 col = bg;
    if (mask > 0.) {
        // Filter the normals over the footprint of the reflection. This keeps
        // narrow highlights from sparkling when the sculpture pulses.
        float2 dx = float2(max(.0012,.85/f.view.y)/reliefSize.x,0.);
        float2 dy = float2(0.,dx.x*reliefSize.x/reliefSize.y);
        g.xy = .2*(g.xy + surface.sample(linearSampler,uv-dx).xy
                        + surface.sample(linearSampler,uv+dx).xy
                        + surface.sample(linearSampler,uv-dy).xy
                        + surface.sample(linearSampler,uv+dy).xy);
        float3 shell = chrome(q,g,t,angle,wave,f);
        // Ease out subpixel reflections along the ear and shoulder contours.
        shell *= .37+.63*smoothstep(.0006,.004,g.w);
        col = mix(bg,shell+bg*(.024+.102*s.w),mask);
    }
    // Paired fans of light cross at the brow. The narrow reflected portion
    // curves down the cheek while the outer part flares into the tunnel.
    float2 axis = turn(q-float2(0.,.068),angle);
    float mid = .68*s.y+h.x;
    float beam = axis.y+.38*abs(axis.x);
    float k = .01+.19*abs(axis.x);
    float glow = exp(-sqr(beam/(k*2.3)));
    float hot = exp(-sqr(beam/(k*.64)));
    float illumination = .14+1.51*mid+.68*s.w;
    float3 amber = float3(1.,.68,.38);
    float3 light = amber*glow*.43 + hot*(.62+.46*film(.12*beam/k+.035*t));
    col += light*illumination*(.69+.46*sin(5.*axis.x+1.4*t))*(1.-.48*mask);
    float arc = abs(length(float2(axis.x,axis.y*1.4+.52))-.72);
    col += (.16+.84*hot)*(.66+.7*amber)*illumination*exp(-sqr(arc/.09));
    float sheen = s.x*.29+s.w*.64+s.z*.35;
    float fringe = .011+.013*min(1.4,sheen);
    float border = exp(-sqr(g.w/fringe));
    col += border*(.29+sheen)*(.88*film(g.w/fringe*.44+.11*sin(.8*t)+.17*q.y)+.19*ramp(f,.53));
    col *= (1.-.36*min(1.,f.motion.y))*(1.-.44*smoothstep(.55,1.14,r));
    return float4(1.-exp(-max(0.,col)),1.);
}
