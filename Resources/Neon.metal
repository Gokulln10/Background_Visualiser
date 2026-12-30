// The core narrows with distance, but its integrated light stays visible
// when a gate or ring recedes to less than one pixel.
float3 neonTube(float distance, float width, float pixel, float3 dye) {
    float w = max(width,.72*pixel);
    float d = abs(distance)/w;
    return (width/w)*((1.8*dye+.58)*bell(d)+dye*(.72*exp(-.43*d)+.24*exp(-.085*d)));
}

float4 finishGlow(float3 light, float2 pos, float2 viewport) {
    float2 uv = pos/viewport-.5;
    light *= 1.-.65*dot(uv,uv);
    return float4(1.-exp(-light)+.012*(hash(pos)-.5),1.);
}

float4 neonFrame(float3 light, float2 pos, constant Frame &f) {
    return finishGlow(light*(1.+.24*f.sound.w-.26*f.motion.y),pos,f.view.xy);
}

fragment float4 rotor(float4 pos [[position]], constant Frame &f [[buffer(0)]],
                      constant float *bands [[buffer(1)]]) {
    float pixel = 1./min(f.view.x,f.view.y);
    float2 p = (pos.xy-.5*f.view.xy)*pixel;
    float4 s = f.sound, h = f.accents;
    float t = f.view.z, r = length(p);
    float high = .5*s.z+.74*h.y;
    float pulse = h.w*bell(18.*(r-.08-1.91*h.z));
    float scale = 1.+.09*s.x+.18*s.w-.14*f.motion.y;
    float3 col = float3(.007,.01,.032)+.16*f.a.rgb*bell(r/.36);
    float travel = .16+.13*t;
    for (int i=0; i<4; ++i) {
        float z = fract(.25*float(i)+travel);
        float radius = .033*exp2(5.*z)*scale;
        float note = smoothNote(bands,z,f.motion.x);
        float spin = .81*t+.17*s.y+.13*h.x+.88*(z-.66);
        float2 q = abs(turn(p,spin))/radius;
        float2 arm = float2(q.x+q.y,q.x-q.y)*.707107;
        float2 ring = arm-float2(1.+.056*note,0.);
        // The four hexagons turn edge-on into bars, then open again.
        float tilt = .5+.5*cos(1.56*t+2.7*(z-.66));
        ring.x /= .12+.88*tilt;
        float2 u = abs(turn(ring,1.14*t+z+.34*s.y));
        float d = max(u.x,dot(u,float2(.5,.8660254)))-.265-.025*note;
        float3 ice = mix(f.a.rgb,f.b.rgb,.5+.48*cos(9.*z+.72*t));
        float3 hot = mix(f.c.rgb,f.d.rgb,.5+.5*sin(1.25*t+z));
        float3 tube = neonTube(d,.028+.009*s.x,pixel/radius,ice);
        tube += .46*neonTube(d-.074,.012,pixel/radius,f.a.rgb);
        tube += .29*neonTube(d+.055,.012,pixel/radius,hot);
        float lane = abs(arm.y)-.075-.071*arm.x;
        float beam = bell(lane*57.)+.32*bell(lane*15.)+.72*bell((lane+.08)*91.);
        beam *= smoothstep(.08,.37,arm.x)*(1.-smoothstep(.68,1.,arm.x));
        float bars = pow(.5+.5*cos(33.*arm.x-3.7*t),8.)*bell(arm.y*9.)*bell((arm.x-.49)*4.);
        float streak = bell(arm.y*24.)*bell((arm.x-.43)*3.3);
        float3 rays = (beam*ice+bars*hot+streak*hot)*(.4+.88*high+.71*note+.64*pulse);
        float fade = smoothstep(0.,.16,z)*(1.-smoothstep(.83,1.,z));
        col += (tube*(.79+.62*note+.41*s.w+.48*high)+rays)*fade;
    }
    float core = (.43+.73*s.x+.51*h.x)*bell(r/(.07+.054*s.w));
    col += (f.d.rgb+.18)*core+(f.a.rgb+.12)*pulse*.32;
    return neonFrame(col,pos.xy,f);
}

fragment float4 gateway(float4 pos [[position]], constant Frame &f [[buffer(0)]],
                        constant float *bands [[buffer(1)]]) {
    float pixel = 1./min(f.view.x,f.view.y);
    float2 p = (pos.xy-.5*f.view.xy)*pixel;
    float t = f.view.z, travel = .68*t+.28;
    float4 s = f.sound, h = f.accents;
    float mids = tanh(s.y+.63*h.x);
    float high = .6*s.z+.8*h.y;
    float scale = 1.+.09*s.x+.13*s.w-.12*f.motion.y;
    float3 col = float3(.014,.005,.025)+.18*f.c.rgb*bell(length(p)*3.);
    // Project a brushed floor below the vanishing point. Both the grain
    // and the bases of the gates follow the same forward camera motion.
    float2 floorUV = float2(p.x,.24)/max(.012,p.y);
    float grain = noise(float2(floorUV.x*93.,floorUV.y*3.+travel));
    float gloss = .77+.31*grain+.16*noise(float2(floorUV.x*21.,floorUV.y+travel));
    // Keep low and high notes visible on opposite sides even when the
    // gate assigned their frequency has just passed behind the camera.
    float spectrum = smoothNote(bands,pos.x/f.view.x,f.motion.x);
    for (int i=0; i<17; ++i) {
        float z = 1.19+float(i)-fract(travel);
        float gate = floor(travel)+float(i);
        float note = smoothNote(bands,.5+.48*sin(.55*gate),f.motion.x);
        float pulse = h.w*bell((z-17.+62.*h.z)*.45);
        float size = .54*scale*(1.+.024*note)/z;
        float angle = -.19*z-.12+.14*cos(.37*t)+.11*mids+.036*note;
        // Below the base, extend the two floor intersections into reflections.
        float below = p.y-.41*size;
        float2 q = abs(turn(float2(p.x,min(p.y,.41*size)),-angle));
        float d = max(q.x,q.y)-size;
        float width = size*(.017+.006*s.x+.004*note);
        float3 warm = pow(mix(f.c.rgb,f.d.rgb,.38+.38*cos(1.57*gate+.66*t)),float3(1.55));
        float3 cool = mix(f.a.rgb,f.b.rgb,.42+.24*sin(gate));
        float3 dye = mix(warm,cool,smoothstep(.29,.9,cos(2.46*gate+.58*t)));
        float gain = (1.-smoothstep(12.,17.,z))*(.85+.49*note+.32*high+.68*pulse+.8*spectrum);
        float3 light = neonTube(d,width,pixel,dye);
        if (below > 0.) {
            float blur = width+below*(.22+.075*grain);
            float reflection = bell(d/blur)+.43*bell(d/(blur+.19*size));
            float3 floorLight = dye*gloss*reflection*size/(size+2.4*below);
            light = mix(light,floorLight,smoothstep(0.,.11*size,below));
        }
        col += gain*light;
    }
    return neonFrame(col,pos.xy,f);
}

// Specular strips on the sides of the flight path. Angular coordinates
// keep them pointing at the vanishing point as the camera rolls.
float3 neonFacets(float2 p, float t, constant Frame &f) {
    float r = max(.001,length(p));
    float angle = atan2(p.y,p.x)+.29*t+.63*r;
    float2 uv = float2(angle*96./tau,log2(r)*3.2-2.6*t);
    float2 cell = floor(uv);
    cell.x = cell.x-96.*floor(cell.x/96.);
    float seed = hash(cell);
    float2 q = fract(uv)-.5;
    float mirror = bell(3.*q.y)*bell(2.*q.x)+1.6*bell(28.*(q.x-.33))*bell(5.*q.y);
    float3 hue = mix(f.a.rgb,f.c.rgb,.5+.5*sin(3.*angle+2.*seed));
    return hue*mirror*pow(seed,5.)*smoothstep(.035,.24,r);
}

fragment float4 beacons(float4 pos [[position]], constant Frame &f [[buffer(0)]]) {
    float2 p = (pos.xy-.5*f.view.xy)/min(f.view.x,f.view.y);
    float t = f.view.z;
    float3 dye = mix(f.c.rgb,f.b.rgb,smoothstep(-.3,.32,p.y+.16*sin(4.*p.x+t)));
    float3 col = float3(.005,.007,.024)+dye*.11*bell(length(p)*1.42);
    col += neonFacets(p,t,f)*(.35+.34*f.sound.y+.36*f.accents.x);
    col += specks(turn(p,.2*t)*38.,t)*(.23+.58*f.sound.z+f.accents.y)*(dye+.22);
    return neonFrame(col,pos.xy,f);
}

vertex SparkVertex lampVertex(uint i [[vertex_id]], uint id [[instance_id]],
                              constant Frame &f [[buffer(0)]], constant float *bands [[buffer(1)]]) {
    float j = float(id), t = f.view.z;
    float4 s = f.sound, h = f.accents;
    float seed = hash(float2(j,6.));
    float age = fract(hash(float2(j,14.))+.17*t);
    float depth = exp2(4.6*age-3.96);
    float a = tau*hash(float2(j,39.))+.3*t+.22*s.y+.14*h.x;
    float note = smoothNote(bands,seed,f.motion.x);
    float high = .56*s.z+.75*h.y;
    float pulse = h.w*bell(9.*(age-.13-3.2*h.z));
    float radius = (.35+.64*seed)*depth*(1.+.12*s.x+.15*s.w-.11*f.motion.y);
    float2 centre = float2(1.27*cos(a),sin(a))*radius;
    float size = (.017+.173*depth)*(.48+.65*hash(float2(j,7.))+.25*note);
    size *= 1.+.29*s.x+.39*s.w+.18*high-.23*f.motion.y;
    float2 corner = 2.*float2(i&1u,i>>1u)-1.;
    float3 cold = mix(f.a.rgb,f.b.rgb,.41+.32*seed);
    float3 warm = mix(f.c.rgb,f.d.rgb,.19*seed);
    float3 dye = hash(float2(j,2.)) < .5 ? cold : warm;
    float fade = smoothstep(0.,.22,age)*(1.-smoothstep(.83,1.,age));
    float gain = .46+.27*s.y+.37*h.x+.36*high+.65*note+.79*pulse+.35*s.w-.24*f.motion.y;
    SparkVertex out;
    out.position = float4((centre+size*corner)*2.*min(f.view.x,f.view.y)/f.view.xy,0.,1.);
    out.local = corner;
    out.colour = dye*dye*fade*gain*(.6+.73*seed);
    return out;
}

fragment float4 lampLight(SparkVertex in [[stage_in]]) {
    float d = dot(in.local,in.local);
    float core = exp(-106.*d);
    float glow = 1.24*exp(-36.*d)+.34*exp(-8.*d);
    float glint = .29*bell(53.*in.local.y)*bell(3.*in.local.x);
    return float4(in.colour*(glow+glint+1.8*core)+.52*core*core*length(in.colour),0.);
}

float triangleEdge(float2 p) {
    return max(-p.y,.5*p.y+.8660254*abs(p.x));
}

fragment float4 delta(float4 pos [[position]], constant Frame &f [[buffer(0)]],
                      constant float *bands [[buffer(1)]]) {
    float pixel = 1./min(f.view.x,f.view.y);
    float2 p = (pos.xy-.5*f.view.xy)*pixel;
    float4 s = f.sound, h = f.accents;
    float t = f.view.z;
    float high = .58*s.z+.74*h.y;
    float3 col = float3(.013,.006,.029)+neonFacets(p,t,f)*(.65+.72*high);
    col += (.34+f.d.rgb)*specks(17.*turn(p,-.3*t),t)*(.74+high);
    for (int i=0; i<6; ++i) {
        float z = fract(float(i)/6.+.12+.188*t);
        float note = smoothNote(bands,z,f.motion.x);
        float pulse = h.w*bell(10.*(z-.16-3.1*h.z));
        float size = .014*exp2(5.7*z)*(1.+.11*s.x+.18*s.w+.05*note-.15*f.motion.y);
        float2 q = turn(p,.51*t+2.4*z+.38*s.y+.16*h.x);
        float d = triangleEdge(q)-size;
        float width = size*(.019+.008*s.x+.005*note);
        float3 hue = mix(f.b.rgb,f.c.rgb,.5+.41*sin(9.*z+t));
        float3 tube = neonTube(d,width,pixel,hue*hue+.045);
        float rim = triangleEdge(turn(q,.18+.09*sin(t)))-1.23*size;
        float stripe = smoothstep(.05,.64,cos(3.*atan2(q.y,q.x)+t+7.*z));
        tube += stripe*neonTube(rim,1.17*width,pixel,pow(f.d.rgb,float3(1.,1.27,3.7)));
        float fade = smoothstep(0.,.26,z)*(1.-smoothstep(.9,1.,z));
        col += tube*fade*(.76+.39*high+.56*note+.48*pulse);
    }
    return neonFrame(col,pos.xy,f);
}

// A tetrahedron connects the four alternating vertices of a cube.
constant uint2 tetraEdges[] = {{0,3},{0,5},{0,6},{3,5},{3,6},{5,6}};

vertex SparkVertex wireVertex(uint i [[vertex_id]], uint id [[instance_id]],
                              constant Frame &f [[buffer(0)]], constant float *bands [[buffer(1)]]) {
    uint edge = id%18u;
    bool cube = edge < 12u;
    float j = float(2u*(id/18u)+(cube ? 0u : 1u));
    float t = f.view.z;
    float4 s = f.sound, h = f.accents;
    float seed = hash(float2(j,3.));
    float age = fract(hash(float2(j,15.))+.155*t);
    float depth = exp2(4.4*age-3.9);
    float a = tau*seed-.37*t+.12*s.y;
    float note = smoothNote(bands,seed,f.motion.x);
    float2 centre = float2(1.26*cos(a),sin(a))*depth*(.61+.43*hash(float2(j,8.)));
    float size = .072*depth*(1.+.33*note+.24*s.w);
    float2 ends[2];
    for (uint k=0; k<2u; ++k) {
        uint bits = cube ? ((edge%4u)*2u+k) : tetraEdges[edge-12u][k];
        float3 v = 2.*float3(bits&1u,(bits>>1u)&1u,(bits>>2u)&1u)-1.;
        if (cube && edge >= 4u) v = edge < 8u ? v.yxz : v.yzx;
        v.yz = turn(v.yz,t*.87+13.*j);
        v.xz = turn(v.xz,t*.72+9.*j);
        ends[k] = centre+size*turn(v.xy,a+t)/(1.-.1*v.z);
    }
    float2 axis = ends[1]-ends[0];
    float2 normal = float2(-axis.y,axis.x)/max(.00001,length(axis));
    float side = (i&1u) ? 1. : -1.;
    float scale = min(f.view.x,f.view.y);
    float width = max(2.2/scale,.009*depth);
    float fade = smoothstep(0.,.25,age)*(1.-smoothstep(.84,1.,age));
    SparkVertex out;
    out.position = float4((ends[i/2u]+side*normal*width)*2.*scale/f.view.xy,0.,1.);
    out.local = float2(side,0.);
    out.colour = (f.a.rgb*f.a.rgb+.27)*fade*(1.06+.62*note+.62*s.z+.78*h.y+.55*s.w);
    return out;
}
