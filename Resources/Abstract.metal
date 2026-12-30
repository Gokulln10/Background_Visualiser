// Abstract is a continuous trefoil. A moving frame along its centre line
// carries the pleated surface and the particles that drift away from it.
struct KnotFrame {
    float3 centre, tangent, across, up;
    float radius, twist, hue, note, pulse;
};

float3 spinKnot(float3 p, constant Frame &f) {
    float t = f.view.z;
    p.yz = turn(p.yz, .49*sin(.43*t+.41)+.18*f.sound.y);
    p.xz = turn(p.xz, .61*sin(.31*t-.36)-.13*f.accents.x);
    p.xy = turn(p.xy, .21*t+.26*sin(.55*t)+.085*f.sound.w);
    return p;
}

KnotFrame alongKnot(float a, constant Frame &f, constant float *bands) {
    float t = f.view.z;
    float4 s = f.sound, h = f.accents;
    // Go up and back down the spectrum to close the loop without a seam.
    float u = .5-.5*cos(a);
    float note = (.5*bandAt(bands,u)+.25*bandAt(bands,u-.022)+.25*bandAt(bands,u+.022))*f.motion.x;
    note = tanh(note);
    float pulse = h.w*exp(-5.*(1.-cos(3.*a-19.*h.z)));
    float mids = tanh(.62*s.y + h.x);
    float stretch = 1.+.04*s.x+.146*tanh(s.w)-.11*f.motion.y+.025*pulse;
    float spread = .111+.012*sin(t*.69)+.009*mids;
    float height = .131+.037*sin(t*.54+.72)+.021*s.x;
    float3 p = float3(spread*sin(a)+.203*sin(2.*a),spread*cos(a)-.203*cos(2.*a),-height*sin(3.*a));
    float3 tangent = normalize(float3(spread*cos(a)+.406*cos(2.*a),
                                      -spread*sin(a)+.406*sin(2.*a),-3.*height*cos(3.*a)));
    float3 across = normalize(cross(tangent,float3(0,0,1)));
    float3 up = cross(tangent,across);
    float twist = 3.*a+.69*t+.8*sin(4.*a-.4*t)+.85*mids;
    float radius = .048+.012*sin(5.*a-.94*t)+.007*cos(3.*a+.42*t);
    radius += .005*s.x+.012*note+.009*s.w+.006*pulse-.006*f.motion.y;
    p += across*(.012+.013*mids)*sin(5.*a+.74*t+.4*mids);
    p += up*(.013+.017*note)*cos(4.*a-.6*t);
    KnotFrame k;
    k.centre = spinKnot(p*stretch,f);
    k.tangent = spinKnot(tangent,f);
    k.across = spinKnot(across*cos(twist)+up*sin(twist),f);
    k.up = cross(k.tangent,k.across);
    k.radius = radius;
    k.twist = twist;
    k.hue = .47+.42*sin(2.*a-.29*t+.68)+.12*cos(5.*a+.35*t);
    k.note = note;
    k.pulse = pulse;
    return k;
}

float4 knotProject(float3 p, constant Frame &f, float freeFlight = 0.) {
    float2 scale = 2.*min(f.view.x,f.view.y)/f.view.xy;
    float2 xy = p.xy*scale/(1.-.4*p.z);
    // Ease large strokes into the frame at high intensity. Detached sparks
    // continue past the boundary instead of collecting along the edges.
    float2 outer = max(abs(xy)-.79,0.);
    xy -= sign(xy)*(outer-.18*tanh(outer/.18))*(1.-freeFlight);
    return float4(xy, .5-.83*p.z, 1.);
}

fragment float4 abstractSky(float4 pos [[position]], constant Frame &f [[buffer(0)]]) {
    float2 p = (pos.xy-.5*f.view.xy)/min(f.view.x,f.view.y);
    float t = f.view.z;
    float2 q = turn(p,.28*t+.6);
    float3 haze = mix(f.a.rgb, f.c.rgb, smoothstep(-.4,.4,q.x));
    float r = length(p*float2(.92,1.06));
    float grain = noise(4.*p+.18*t)+.46*noise(9.*q-.1*t);
    float wave = f.accents.w*exp(-19.*abs(r-.18-1.54*f.accents.z));
    float energy = .53*f.sound.x+.79*f.sound.w+.3*f.sound.y;
    float3 col = float3(.008,.009,.027) + haze*(.038+.063*energy)*grain*exp(-4.*r);
    col += haze*(.095+.12*energy+.09*wave)*exp(-5.6*abs(r-.21))*(.48+.65*grain);
    col += specks(q*18.,t)*(.06+.24*f.sound.z)*(.19+haze);
    return float4(col+.012*(hash(pos.xy)-.5),1);
}

struct KnotVertex {
    float4 position [[position]];
    float3 normal, tangent;
    float3 angles;
    float3 light;
};

vertex KnotVertex knotVertex(uint i [[vertex_id]], uint ring [[instance_id]],
                             constant Frame &f [[buffer(0)]], constant float *bands [[buffer(1)]],
                             constant uint2 &grid [[buffer(2)]]) {
    float a = tau*float(ring+(i&1u))/float(grid.x);
    float b = tau*float(i/2u)/float(grid.y);
    KnotFrame k = alongKnot(a,f,bands);
    float wide = 1.37+.18*sin(3.*a-f.view.z)+.08*f.sound.y;
    float thin = .57+.09*cos(4.*a+f.view.z);
    float3 radial = k.across*(wide*cos(b)) + k.up*(thin*sin(b));
    float rib = 80.*a+2.2*sin(2.*b+k.twist)-2.7*f.view.z;
    float3 p = k.centre+radial*k.radius*(1.+.032*cos(rib));
    KnotVertex out;
    out.position = knotProject(p,f);
    out.normal = normalize(k.across*cos(b)/wide + k.up*sin(b)/thin);
    out.tangent = k.tangent;
    out.angles = float3(a,b,rib);
    out.light = float3(k.hue,k.note,k.pulse);
    return out;
}

fragment float4 knotSurface(KnotVertex in [[stage_in]], constant Frame &f [[buffer(0)]]) {
    float a = in.angles.x, b = in.angles.y, t = f.view.z;
    float4 s = f.sound, h = f.accents;
    float hue = in.light.x+.14*sin(b+.63*t);
    float note = in.light.y, pulse = in.light.z;
    float high = .59*s.z+.84*h.y;
    float rib = in.angles.z;
    // Fade fine lines where the folds converge below one display pixel.
    float visible = 1.-smoothstep(1.,4.,fwidth(rib));
    float ridge = .5+.5*cos(rib);
    float3 n = normalize(in.normal + in.tangent*(.31+.18*high)*sin(rib)*visible);
    float3 dye = pow(ramp(f,hue),float3(1.6));
    float3 other = pow(ramp(f,1.-hue+.18*sin(b)),float3(1.5));
    float3 key = normalize(float3(-.74,.82,.49));
    float3 fill = normalize(float3(.7,-.34,.26));
    float diffuse = saturate(.16+.84*dot(n,key));
    float rim = pow(1.-saturate(n.z), 2.6);
    float3 reflection = reflect(float3(0,0,-1),n);
    float shine = pow(saturate(dot(reflection,key)),19.);
    float stripe = exp(-50.*pow(abs(reflection.y+.46-.25*reflection.x),2.));
    float fibre = 30.*b+3.*sin(5.*a-t)+2.*t;
    float threads = pow(.5+.5*cos(fibre),6.)*(1.-smoothstep(1.5,4.,fwidth(fibre)));
    float3 col = dye*(.1+1.24*diffuse+.29*note) + other*(.035+.33*saturate(dot(n,fill)));
    col *= mix(1.,.14+.99*ridge,visible);
    col += (.12+other)*(.29+.52*high)*pow(ridge,12.)*visible;
    col += (.27+dye)*(.73+.37*s.w+.27*high)*rim;
    col += (dye+.41)*(.33*stripe+1.43*shine);
    col += (.17+dye)*threads*(.27+.47*high+.67*pulse);
    col *= (.9+.2*s.x+.27*s.w+.17*h.x+.75*pulse-.25*f.motion.y);
    col *= 1.48-1.37*in.position.z;
    return float4(1.-exp(-col*1.22),1);
}

struct SparkVertex {
    float4 position [[position]];
    float2 local;
    float3 colour;
};

// Two loose bundles follow the same centre line. The cross section is a
// narrow camera-facing strip so each filament stays visible as it turns.
vertex SparkVertex strandVertex(uint i [[vertex_id]], uint id [[instance_id]],
                               constant Frame &f [[buffer(0)]], constant float *bands [[buffer(1)]],
                               constant uint2 &grid [[buffer(2)]]) {
    float t = f.view.z;
    float a = tau*float(i/2u)/float(grid.x);
    KnotFrame k = alongKnot(a,f,bands);
    float j = float(id%6u);
    float side = (i&1u) ? 1. : -1.;
    float phase = 2.*a-.63*t+.18*j+pi*float(id/6u);
    float b = phase+.49*sin(3.*a+t*.51)-k.twist;
    float high = f.sound.z*.48+f.accents.y;
    float width = k.radius+.023+.008*j+(.024+.018*high)*sin(phase+a)+.027*k.pulse;
    float3 p = k.centre+width*(k.across*cos(b)+k.up*sin(b));
    float2 normal = normalize(float2(-k.tangent.y,k.tangent.x)+.0001);
    float thickness = max(.0032,2./min(f.view.x,f.view.y));
    SparkVertex out;
    out.position = knotProject(p+float3(normal*side*thickness,0),f);
    out.local = float2(side,0);
    float glint = pow(.5+.5*cos(5.*a-1.56*t+.43*j),5.);
    out.colour = (.18+ramp(f,k.hue+.16*sin(phase)))*(.26+glint)*(.31+.52*high+.38*k.pulse);
    return out;
}

vertex SparkVertex sparkVertex(uint i [[vertex_id]], uint id [[instance_id]],
                               constant Frame &f [[buffer(0)]], constant float *bands [[buffer(1)]]) {
    float j = float(id), t = f.view.z;
    float2 corner = float2(i&1u,i>>1u)*2.-1.;
    SparkVertex out;
    // Lay a soft pool of coloured light behind each section of the knot.
    if (id < 48u) {
        KnotFrame k = alongKnot(j*tau/48.,f,bands);
        out.position = knotProject(k.centre,f);
        out.position.xy += corner*.37*min(f.view.x,f.view.y)/f.view.xy;
        out.position.z = .99;
        out.local = .86*corner;
        out.colour = ramp(f,k.hue)*(.16+.14*k.note+.21*f.sound.w+.21*k.pulse);
        return out;
    }
    float seed = hash(float2(j,4.));
    float a = tau*hash(float2(j,1.))+.081*t;
    float b = tau*hash(float2(j,2.))+.41*t;
    float age = fract(hash(float2(j,3.))+t*(.13+.17*seed));
    KnotFrame k = alongKnot(a,f,bands);
    float high = .55*f.sound.z+.82*f.accents.y;
    float flight = age*age*(.23+.32*seed+.19*high)+.053*f.sound.w;
    float3 dir = k.across*cos(b)+k.up*sin(b);
    float3 p = k.centre+dir*(k.radius*1.12+flight)+k.tangent*.063*sin(age*tau);
    float size = .002+.007*seed*seed+.003*high;
    out.position = knotProject(p+float3(corner*size,0),f,smoothstep(.0,.3,flight));
    out.local = corner;
    out.colour = (.32+ramp(f,k.hue))*sin(pi*age)*(.13+seed*seed)*(.34+high+f.sound.w+k.pulse);
    return out;
}

fragment float4 sparkLight(SparkVertex in [[stage_in]]) {
    float d = dot(in.local,in.local);
    // Widen and dim the core of subpixel filaments to avoid sparkling edges.
    float2 pixel = fwidth(in.local);
    float area = 1.+6.*dot(pixel,pixel);
    float lum = exp(-37.*d/area)*rsqrt(area)+.17*exp(-5.*d);
    return float4(in.colour*lum,0.);
}
