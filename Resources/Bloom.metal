// Each whorl has its own petal count and twists more at the tips than
// at the centre. Broaden fine highlights as they fall below a pixel.
float petalLine(float d, float width, float pixel) {
    float scale = rsqrt(width*width+.18*pixel*pixel);
    return width*scale*bell(d*scale);
}

fragment float4 bloom(float4 pos [[position]], constant Frame &f [[buffer(0)]],
                      constant float *bands [[buffer(1)]]) {
    float2 p = (pos.xy-.5*f.view.xy)/min(f.view.x,f.view.y);
    float2 q = float2(.89*p.x+.21*p.y,.98*p.y-.19*p.x);
    float r = length(q), t = f.view.z;
    float4 s = f.sound, hit = f.accents;
    float mids = tanh(s.y+.62*hit.x);
    float high = .54*s.z+.83*hit.y;
    float open = .65+.14*tanh(1.3*s.x)+.18*tanh(s.w)+.13*mids-.135*f.motion.y;
    float phi = atan2(q.y,q.x)+.32*t+.24*mids;
    float pulse = hit.w*bell(24.*(r-.063-1.67*hit.z));
    float3 col = float3(.011,.003,.022)+f.b.rgb*.094*bell(r/.43);
    for (int i=0; i<5; ++i) {
        float j = float(i);
        float reach = .45-.075*j;
        float count = 7.+j;
        float twist = .37*j+.19*sin(.64*t+.81*j);
        float note = smoothNote(bands,.5-.5*cos(phi+twist),f.motion.x);
        float extent = open+.086*note+.028*pulse;
        extent = min(.91,extent)+.09*tanh(max(0.,extent-.91)/.09);
        float radial = r/(reach*extent);
        float a = phi-(.84+.15*mids)*radial+twist+.069*sin(phi*2.+.53*j);
        float m = tau*(fract(a*count/tau+.5)-.5);
        float warp = .95+.094*sin(3.*phi-2.14*radial)+.038*cos(5.*phi-.71*j);
        float d = 1.31*radial/warp-.59;
        float waist = .6+.44*smoothstep(.14,.73,radial);
        float b = m*(.283+.022*cos(3.*a))/waist;
        float edge = sqrt(d*d+b*b+.065*sin(2.*m-3.*radial)*radial+.013*cos(13.*radial+5.*m)+.08)-.77;
        // Derivatives need every lane of the pixel quad, even outside the petal.
        float fibre = m*27.+6.*sin(d*3.)+5.4*sin(2.*m+d*3.)+2.*t;
        float pixel = fwidth(edge), fibreWidth = fwidth(fibre);
        if (edge > .55) continue;
        float glitter = .5+.5*sin(3.6*m+8.*d+.38*j+.88*t);
        float hue = .42+.22*cos(2.*phi-1.4*radial-.3*j)+.14*sin(phi+2.3*radial+2.6)
                  + .10*cos(m+2.*d)+.05*j;
        float3 dye = pow(ramp(f,hue),float3(1.76));
        float3 sheen = pow(ramp(f,hue+.2),float3(1.7));
        float veins = pow(.5+.5*sin(fibre),8.)*(1.-smoothstep(2.,5.,fibreWidth));
        float rim = .68*petalLine(edge,.013,pixel)+.46*bell(edge*28.)+.43*bell(edge*10.)+.12*bell(edge*5.);
        float sparkle = petalLine(edge+.037,.008,pixel)*glitter
                      + petalLine(edge+.093,.006,pixel)*(.5-.46*cos(4.*m+7.*d));
        float light = .082+.5*bell((edge+.19)*7.)*glitter+.19*bell((b+.076)*12.);
        light += veins*(.062+.39*bell(edge*3.8))*(1.+high);
        float3 petal = dye*light*(1.-smoothstep(-.003,.017,edge));
        petal += (sheen+.055)*(rim*(.23+.65*glitter)+.53*sparkle)*(1.+.53*high+.54*pulse);
        petal += (.62*sparkle+1.4*petalLine(edge,.0065,pixel))*pow(glitter,5.);
        float depth = smoothstep(-.04,.21,radial);
        col *= 1.-.83*(1.-smoothstep(-.08,.016,edge))*depth;
        col += petal*depth*(.78+.32*note+.36*mids+.32*s.w-.24*f.motion.y);
    }
    float dust = specks(46.*turn(p,.13*t),t)+.64*specks(117.*p-.1*t,t);
    col += f.d.rgb*(.92*bell((r-.021)*56.)+.4*bell(r*15.)+.15*pulse);
    col += (f.d.rgb+.24)*dust*((.11+.36*high)*bell(2.45*r)+.56*pulse+2.*bell(15.*r));
    return float4(pow(1.-exp(-col*1.22),float3(.84))+.012*(hash(pos.xy)-.5),1.);
}
