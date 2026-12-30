// Only elapsed time, viewport and palette drive these scenes. In particular,
// paletteAt has no transient hue shift, unlike the music-reactive ramp.
fragment float4 orbit(float4 pos [[position]], constant Frame &f [[buffer(0)]]) {
    float px = 1./min(f.view.x,f.view.y);
    float2 p = (pos.xy-.5*f.view.xy)*px;
    float t = f.view.z, r = length(p);
    float3 col = float3(.008,.004,.028)+.12*f.d.rgb*bell(3.3*r);
    col += specks(26.*turn(p,.05*t),.66*t)*(.18+f.b.rgb)*.51;
    // Each layer folds into six sectors around a different axis. The
    // projected hexagons precess slowly around a shared hub.
    for (int i=0; i<3; ++i) {
        float j = float(i);
        float a = .17*t*(1.-j)+.46*j+.16*sin(.27*t+j);
        float2 q = turn(p,a);
        q.y *= 1.06+.29*sin(.28*t+1.9*j);
        float span = tau/6.;
        float azimuth = atan2(q.y,q.x);
        float sector = floor(azimuth/span+.5);
        q = turn(q,-sector*span);
        float radius = .135+.153*j+.023*sin(.3*t+3.*j);
        float3 hue = paletteAt(f,.5+.48*sin(.32*t+2.1*j+azimuth));
        float2 cell = q-float2(radius,0.);
        float2 v = abs(turn(cell,.31*t+.52*j));
        float d = max(v.x,dot(v,float2(.5,.8660254)))-.306*radius;
        float trace = .54+.46*cos(6.*atan2(cell.y,cell.x)-1.24*t+j);
        float mask = 1.-smoothstep(.37,.5,length(cell)/radius);
        col += mask*neonTube(d,.011*radius,px,hue*hue)*(.52+1.4*trace);
        col += mask*.55*neonTube(d+.056*radius,.0047*radius,px,hue);
        float path = length(q)-radius;
        float arc = .5+.5*cos(6.*atan2(q.y,q.x)+.7*t+2.*j);
        col += neonTube(path,.0009,px,hue)*arc*.53;
        col += hue*(.18*bell(length(cell)/(.31*radius))+.32*bell(path/.009)*pow(arc,12.));
    }
    col += (f.a.rgb+.22)*(.54*bell(36.*r)+.87*bell((r-.049)*420.));
    return finishGlow(col,pos.xy,f.view.xy);
}

fragment float4 slipstream(float4 pos [[position]], constant Frame &f [[buffer(0)]]) {
    float px = 1./min(f.view.x,f.view.y);
    float2 p = (pos.xy-.5*f.view.xy)*px;
    float t = f.view.z;
    float2 bend = float2(.135*sin(.31*t),.087*cos(.43*t));
    float3 col = float3(.002,.004,.019)+.15*f.a.rgb*bell(length(p-bend)*4.);
    // Constant spacing in log depth keeps the flight smooth as the near
    // frame leaves the screen and a new one appears at the far end.
    for (int i=0; i<24; ++i) {
        float z = fract((float(i)+1.4*t)/24.);
        float extent = .021*exp2(6.1*z);
        float roll = .18*t-3.8*z+.48*sin(.27*t+4.*z);
        float2 q = abs(turn(p-bend*(1.-z),roll))/extent;
        float d = length(max(q-.94,0.))+min(max(q.x,q.y)-.94,0.)-.06;
        float3 hue = paletteAt(f,.47+.44*sin(7.*z+.3*t+q.x-q.y));
        float3 glass = hue*hue;
        float edge = bell((d-.046)*43.)+.3*bell((d-.088)*88.);
        float3 frame = neonTube(d,.007,px/extent,glass);
        frame += glass*(.22*edge+.38*bell(d*23.)*bell(5.*(q.x-q.y)));
        float fade = smoothstep(0.,.25,z)*(1.-smoothstep(.89,1.,z));
        col += frame*fade*(.77+.17*cos(6.*z+t));
    }
    return finishGlow(col,pos.xy,f.view.xy);
}

fragment float4 lumen(float4 pos [[position]], constant Frame &f [[buffer(0)]]) {
    float2 p = (pos.xy-.5*f.view.xy)/min(f.view.x,f.view.y);
    float t = f.view.z;
    float3 hue = mix(f.a.rgb,f.c.rgb,.5+.45*sin(3.5*p.x+4.*p.y-.23*t));
    float mist = noise(3.*p+.07*t)+.33*noise(10.*p-.04*t);
    float3 col = float3(.006,.008,.026)+.265*hue*mist*bell(p.y*2.8);
    col += (.25+hue)*specks(36.*turn(p,.073*t),.55*t)*.46;
    return finishGlow(col,pos.xy,f.view.xy);
}

vertex SparkVertex moteVertex(uint i [[vertex_id]], uint id [[instance_id]],
                              constant Frame &f [[buffer(0)]]) {
    float j = float(id), t = f.view.z;
    float seed = hash(float2(j,67.));
    float age = fract(hash(float2(j,28.))+t*(.047+.034*seed));
    float depth = exp2(3.55*age-2.88);
    float lane = id%2u == 0u ? 1. : -1.;
    float angle = 6.2*age+.23*t+1.45*sin(37.*j);
    float2 p = float2(.72*cos(angle),.44*sin(angle))*lane;
    p += .39*float2(sin(15.*j+.25*t),cos(17.*j-.19*t));
    p = turn(p*depth,.19*sin(.26*t));
    float2 corner = 2.*float2(i&1u,i>>1u)-1.;
    float size = (.012+.153*depth)*(.34+seed*seed);
    float3 dye = lane > 0. ? mix(f.a.rgb,f.b.rgb,seed) : mix(f.c.rgb,f.d.rgb,.52*seed);
    float fade = smoothstep(0.,.34,age)*(1.-smoothstep(.73,1.,age));
    SparkVertex out;
    out.position = float4((p+corner*size)*2.*min(f.view.x,f.view.y)/f.view.xy,0.,1.);
    out.local = corner;
    out.colour = dye*dye*fade*(.32+.81*seed);
    return out;
}

fragment float4 moteLight(SparkVertex in [[stage_in]]) {
    float r = length(in.local);
    float glow = .24*bell(2.41*r)+.38*bell(5.8*r);
    float disc = 1.-smoothstep(.135,.18,r);
    float rim = bell((r-.165)*54.);
    return float4(in.colour*(glow+.67*disc+.28*rim)+.42*length(in.colour)*bell(13.*r),0.);
}

fragment float4 vortex(float4 pos [[position]], constant Frame &f [[buffer(0)]]) {
    float px = 1./min(f.view.x,f.view.y);
    float2 p = (pos.xy-.5*f.view.xy)*px;
    float t = f.view.z;
    float3 col = float3(.008,.004,.022)+.32*neonFacets(p,.46*t,f);
    col += (.25+f.d.rgb)*specks(21.*turn(p,-.13*t),t)*.48;
    // Inner and outer triangles rotate in opposite directions.
    for (int i=0; i<10; ++i) {
        float z = fract(.1*float(i)+.074*t);
        float size = .022*exp2(5.4*z);
        float angle = .23*t+2.64*z+.43*cos(.24*t-5.*z);
        float2 q = turn(p,angle);
        float d = triangleEdge(q)-size;
        float3 hue = paletteAt(f,.58+.41*sin(6.*z+.4*t));
        float3 gate = neonTube(d,.012*size,px,hue*hue);
        float edge = triangleEdge(-turn(q,-.58*t+.93*z))-size*.79;
        float sheen = .5+.5*cos(3.*atan2(q.y,q.x)-t+8.*z);
        gate += neonTube(edge,.005*size,px,f.b.rgb)*(.29+.57*sheen);
        gate += hue*bell((d/size-.084)*20.)*sheen*.27;
        col += gate*smoothstep(0.,.24,z)*(1.-smoothstep(.86,1.,z));
    }
    return finishGlow(col,pos.xy,f.view.xy);
}
