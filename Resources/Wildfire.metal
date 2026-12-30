struct EmberVertex {
    float4 position [[position]];
    float size [[point_size]];
    float heat;
};

// Sample a twisted sheet of particles. Where the sheet turns edge-on,
// many particles occupy the same pixel and form the white-hot folds.
vertex EmberVertex fireVertex(uint i [[vertex_id]], constant Frame &f [[buffer(0)]],
                              constant float *bands [[buffer(1)]], constant uint &count [[buffer(2)]]) {
    float2 id = float2(i%1024u,i/1024u);
    float t = f.view.z;
    float4 s = f.sound, hit = f.accents;
    float u = 2.5*hash(id+13.)-1.25;
    float seed = hash(id+92.);
    float jitter = hash(id+4.)+hash(id+17.)+hash(id+37.)-1.5;
    float theta = 2.4*float(i%38u)+jitter*(i%4u == 1u ? .37 : .094)+.27*t;
    float note = smoothNote(bands,.5+.43*u,f.motion.x);
    float pulse = hit.w*bell(10.*(abs(u)-.06-4.1*hit.z));
    float mids = tanh(.9*s.y+.61*hit.x);
    float high = .65*s.z+.79*hit.y;
    float surge = .58*tanh(1.6*s.x)+.66*tanh(s.w)-.36*f.motion.y;
    float twist = theta+(4.75+1.4*surge)*u+1.63*sin(3.6*u+1.35+.67*t)+.26*mids;
    float radius = .12+.057*cos(4.*u-1.2+.8*t)+.055*sin(7.*u+1.2-.66*t)+.052*sin(3.*theta+5.*u);
    radius *= .69+.37*surge+.17*note+.1*pulse;
    radius += .008*abs(jitter*jitter*jitter);
    float2 ring = radius*float2(cos(twist),sin(twist));
    float bend = .108*sin(5.*u+.68+.76*t)+.039*sin(8.*u+.7-.41*t);
    float x = (.47+.19*surge)*u+.12*sin(4.6*u+.35+.41*t)+.73*ring.x+.6*ring.y*sin(4.*u-1.);
    float y = -.16*u+bend+ring.y+.33*ring.x+.054*mids*sin(6.*u+.5*t);
    float2 p = float2(x,y);
    p.x += .039*sin(18.*y+3.*x)+.018*sin(25.*ring.x+12.*u+.59*t);
    p.y += .065*sin(8.*x-4.*y-.6)+.015*sin(38.*x+21.*ring.y);
    p += float2(.026*sin(14.*p.y+13.*p.x),.019*sin(20.*p.x+26.*p.y+.8*t));
    if (abs(p.y) > .35) p.y = sign(p.y)*(.35+.14*tanh((abs(p.y)-.35)/.14));

    float area = f.view.x*f.view.y/float(count);
    float size = max(3.,3.9*sqrt(area));
    float stripe = sin(3.*theta-1.9*u);
    float light = bell(u*.98)*(.36+.64*pow(abs(cos(8.*u+theta)),4.))*(.45+.55*stripe*stripe);
    light *= (.45+.35*surge+.4*note+.32*pulse+.12*mids)*area*5.2/(size*size);
    // Loose embers travel away from the sheet and fade before respawning.
    if (i%43u == 0u) {
        float age = fract(hash(id+63.)+t*(.13+.15*seed));
        float travel = age*age*(.12+.29*high+.31*pulse+.14*s.w);
        p += travel*float2(1.4*sin(theta),cos(theta)-.5);
        size *= .38+.29*seed;
        light = (.34+high+.64*s.w+pulse)*(.18+seed*seed*3.)*sin(pi*age);
    }
    EmberVertex out;
    out.position = float4(1.15*p.x,-1.94*p.y,0.,1.);
    out.size = size;
    out.heat = light;
    return out;
}

fragment float fireHeat(EmberVertex in [[stage_in]], float2 coord [[point_coord]]) {
    float2 q = 2.*coord-1.;
    return in.heat*exp(-5.*dot(q,q));
}

fragment float4 wildfire(float4 pos [[position]], constant Frame &f [[buffer(0)]],
                         texture2d<float> heat [[texture(0)]]) {
    constexpr sampler linearFilter(filter::linear, mip_filter::linear, address::clamp_to_edge);
    float2 uv = pos.xy/f.view.xy;
    float lod = max(1.,log2(f.view.y*.009));
    float core = heat.sample(linearFilter,uv,level(0.)).r;
    float plume = heat.sample(linearFilter,uv,level(lod)).r;
    float glow = heat.sample(linearFilter,uv,level(lod+2.6)).r;
    float v = pow(.62*core+.38*plume,.74);
    float3 dye = pow(ramp(f,.29+.12*sin(7.*uv.x+.43*f.view.z)),float3(1.94));
    float3 hot = pow(ramp(f,.66),float3(1.65));
    float3 col = float3(.007,.0025,.006)+dye*(1.32*v+.65*glow);
    col += (.018+hot)*(.64*v*v+.21*plume);
    col += (.28+.52*f.d.rgb)*.14*v*v*v;
    col *= 1.+.46*f.sound.w+.24*f.sound.z+.23*f.accents.y-.34*f.motion.y;
    return float4(pow(1.-exp(-col),float3(.85))+.014*(hash(pos.xy)-.5),1.);
}
