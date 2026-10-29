// Begotten (1990) film aesthetic — E. Elias Merhige
// Pipeline: grayscale → Gaussian blur → halation → adaptive threshold (×2) →
//           organic grain → temporal ghosting → scratches/hair/mold → vignette→

extern float time;
extern vec2  resolution = vec2(800.0, 600.0);
extern Image prevFrame;
extern float flickerIntensity = 0.03; // 0 = stable exposure,  1 = full projector-lamp flicker
extern float waveIntensity = 1; // 0 = no spatial jitter, 1 = big wave distortion
extern float colorDrift = 0.0; // -1 = negative color drift, 0 =no color drift, 1 = color drift
extern float contrastA = 0.8; // contrast of layer A (e.g. 0.6 — semi-binary)
extern float contrastB = 0.0; // contrast of layer B (e.g. 0.0 — soft grayscale)
extern vec3  colorDark = vec3(0.0, 0.0, 0.0); // replaces black  (Love2D: {r, g, b} in 0..1)
extern vec3  colorLight = vec3(1.0, 1.0, 1.0); // replaces white  (Love2D: {r, g, b} in 0..1)

// ---------------------------------------------------------------------------
// Hash / noise primitives
// ---------------------------------------------------------------------------
float hash11(float n) {
    return fract(sin(n) * 43758.5453123);
}

float hash21(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Fractal Brownian Motion (FBM) for organic noise patterns
float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 5; i++) { // 5 octaves of FBM. Affects performance of the noise pattern
        v += a * vnoise(p);
        p *= 2.1;
        a *= 0.5;
    }
    return v;
}

// IQ domain-warp: fbm( p + fbm(p) ) gives corded, biological flowing patterns
float warp_fbm(vec2 p) {
    vec2 q = vec2(
        fbm(p + vec2(0.0, 0.0)),
        fbm(p + vec2(5.2, 1.3))
    );
    return fbm(p + 3.5 * q);
}

// Distance from point p to line segment [a, b]
float segDist(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a;
    vec2 ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h);
}

// ---------------------------------------------------------------------------
// Main effect
// ---------------------------------------------------------------------------
vec4 effect(vec4 color, Image texture, vec2 uv, vec2 screen_coords) {
    vec2  texel  = 1.0 / resolution;
    float frameN = floor(time * 24.0);   // discrete 24-fps film frame index

    // ========================================================================
    // 1. EXPOSURE FLICKER
    //    flickerIntensity=0: constant exposure; =1: strong projector-lamp flicker.
    //    Three layers: fast sinusoidal, per-frame random, slow rolling drift.
    // ========================================================================
    float fAmp   = mix(0.0, 0.09,  flickerIntensity);
    float fBias  = mix(0.0, 0.04,  flickerIntensity);
    float fDrift = mix(0.0, 0.05,  flickerIntensity);
    float flicker = 1.0
        + fAmp   * sin(time * 11.3 + 1.7)
        + fBias  * hash11(frameN * 0.13)
        + fDrift * sin(time * 0.71 + hash11(frameN * 0.03) * 6.28);

    // ========================================================================
    // 2. SPATIAL JITTER  (organic camera breathing + optical-printer wobble)
    // ========================================================================
    float jScale = mix(0.0, 0.0025, waveIntensity);
    vec2 jitter = vec2(
        fbm(vec2(uv.y * 7.0,        time * 0.35))         * 2.0 - 1.0,
        fbm(vec2(uv.x * 7.0 + 53.1, time * 0.35 + 21.7)) * 2.0 - 1.0
    ) * jScale;

    // Occasional whole-frame vertical jump (film gate slip) — scaled by waveIntensity
    float jumpT  = floor(time * 4.0);
    float jumpOn = step(0.296, hash11(jumpT * 71.3)); // 0.296 -- was 0.96
    float jumpY  = (hash11(jumpT * 97.1) * 2.0 - 1.0) * 0.005; // 0.005 -- was 0.022
    jitter.y += jumpOn * jumpY;

    // Apply the jittered UV coordinates.
    vec2 juv = clamp(uv + jitter, vec2(0.001), vec2(0.999));

    // ========================================================================
    // 3. GAUSSIAN BLUR + LOCAL MEAN  (5x5 combined pass)
    //    Blur   -> simulates 16-mm lens softness
    //    Mean   -> local average for Sauvola-style adaptive threshold
    // ========================================================================
    float luma      = 0.0;
    float localMean = 0.0;
    float blurW     = 0.0;

    for (int bx = -2; bx <= 2; bx++) {
        for (int by = -2; by <= 2; by++) {
            float d2 = float(bx * bx + by * by);
            float w  = exp(-d2 * 0.25);

            float bl = dot(Texel(texture, juv + vec2(float(bx), float(by)) * texel).rgb,
                           vec3(0.299, 0.587, 0.114));
            luma  += bl * w;
            blurW += w;

            float ml = dot(Texel(texture, juv + vec2(float(bx), float(by)) * texel * 3.5).rgb,
                           vec3(0.299, 0.587, 0.114));
            localMean += ml;
        }
    }
    luma      = clamp((luma / blurW) * flicker, 0.0, 1.0);
    localMean = clamp((localMean / (25.0 + colorDrift)) * flicker, 0.0, 1.0);

    // ========================================================================
    // 4. HALATION  (film emulsion light-scatter: bright areas bleed outward)
    //    Re-uses localMean (wide sample) as bloom source -- zero extra fetches.
    // ========================================================================
    float halation = max(localMean - 0.52, 0.0) * 1.3;
    luma = clamp(luma + halation, 0.0, 1.0);

    // ========================================================================
    // 5. TEMPORAL GHOSTING  (optical-printer re-exposure / burn-in)
    //    Previous frame sampled at its own frame jitter (time-offset FBM).
    //    Three offset sub-samples: brightest wins (optical over-burn).
    // ========================================================================
    float prevT = time - (1.0 / 24.0);
    vec2  jPrev = vec2(
        fbm(vec2(uv.y * 7.0,        prevT * 0.35))        * 2.0 - 1.0,
        fbm(vec2(uv.x * 7.0 + 53.1, prevT * 0.35 + 21.7)) * 2.0 - 1.0
    ) * 0.0025;
    vec2 juvP = clamp(uv + jPrev, vec2(0.001), vec2(0.999));

    float prevL1 = dot(Texel(prevFrame, juvP).rgb,                           vec3(0.299, 0.587, 0.114));
    float prevL2 = dot(Texel(prevFrame, juvP + vec2( 0.0013, -0.0007)).rgb,  vec3(0.299, 0.587, 0.114));
    float prevL3 = dot(Texel(prevFrame, juvP + vec2(-0.0007,  0.0013)).rgb,  vec3(0.299, 0.587, 0.114));
    float prevLuma = max(prevL1, max(prevL2, prevL3)) * 0.75;
    luma = mix(luma, prevLuma, 0.20);
    float lumaForBlend = luma;   // grayscale reference for contrastIntensity blend

    // ========================================================================
    // 6. ADAPTIVE THRESHOLD -- 1st pass  (Sauvola-style local contrast)
    // ========================================================================
    // threshBias random component scaled by flickerIntensity: zero = constant threshold
    // float threshBias = -0.03 + 0.07 * flickerIntensity * hash11(frameN * 7.31);
    // float thresh1    = step(localMean + threshBias, luma);

    // ========================================================================
    // 7. ORGANIC FILM GRAIN  (coarse biological blobs + medium + fine hash)
    // ========================================================================
    float grainT  = floor(time * 18.0);

    float grainCoarse = fbm(juv * resolution * 0.025   + vec2(grainT * 37.1,  grainT * 41.3));
    float grainMed    = fbm(juv * resolution * 0.080   + vec2(grainT * 71.3,  grainT * 53.7));
    float grainFine   = hash21(juv * resolution        + vec2(grainT * 317.1, grainT * 173.9));
    float grain = grainCoarse * 0.40 + grainMed * 0.35 + grainFine * 0.25;
    grain = clamp((grain - 0.45) * 8.0, -1.0, 1.0);

    // float filmVal = clamp(thresh1 + grain * 0.35, 0.0, 1.0);
    float filmVal = luma; // clamp(luma + grain * 0.35, 0.0, 1.0);

    // ========================================================================
    // 8. ADAPTIVE THRESHOLD -- 2nd pass  (re-print binarization)
    //    Double-threshold is the core of the Begotten "re-copied film" look.
    // ========================================================================
    filmVal = step(0.5, filmVal);

    // ========================================================================
    // 9. EMULSION TEXTURE OVERLAY  (domain-warped FBM for organic soft blur)
    //    warp_fbm = fbm(p + fbm(p)) -- corded, biological flowing texture.
    //    Wide smoothstep range gives softer, less binary blending.
    // ========================================================================
    vec2  eSeed    = juv * resolution * 0.038 + vec2(grainT * 7.3, grainT * 11.1);
    float texGrain = warp_fbm(eSeed + vec2(grainT * 3.7, grainT * 5.3));
    texGrain  = smoothstep(0.28, 0.72, texGrain);
    filmVal   = step(0.46, mix(filmVal, texGrain, 0.25));

    // ========================================================================
    // 10. FILM SCRATCHES  (white vertical with organic width, second white,
    //                      dark vertical, horizontal tram line)
    // ========================================================================
    float scrT = floor(time * 10.0);

    // White vertical scratch with FBM-modulated width (non-uniform line)
    float scrX    = hash11(scrT * 37.17);
    float scrWB   = 0.0004 + 0.0012 * hash11(scrT * 51.73);
    float scrwarp_fbm = scrWB * fbm(vec2(uv.y * 28.0, scrT * 7.1)) * 0.55;
    float scrOn   = step(0.88, hash11(scrT * 97.31));
    filmVal = max(filmVal, scrOn * (1.0 - step(scrWB + scrwarp_fbm, abs(uv.x - scrX))));

    // Second white scratch (slower change rate)
    float scrT2   = floor(time * 6.0);
    float scrX2   = hash11(scrT2 * 53.71 + 10.0);
    float scrW2   = 0.0003 + 0.0008 * hash11(scrT2 * 71.31);
    float scrOn2  = step(0.93, hash11(scrT2 * 113.17));
    filmVal = max(filmVal, scrOn2 * (1.0 - step(scrW2, abs(uv.x - scrX2))));

    // // Dark vertical scratch
    // float dScrX   = hash11(scrT * 61.37 + 5.1);
    // float dScrW   = 0.0003 + 0.0007 * hash11(scrT * 43.71);
    // float dScrOn  = step(0.91, hash11(scrT * 113.13));
    // filmVal *= 1.0 - dScrOn * (1.0 - step(dScrW, abs(uv.x - dScrX)));

    // // Horizontal tram line (processing artifact, semi-transparent)
    // float tramT    = floor(time * 15.0);
    // float tramY    = hash11(tramT * 73.17);
    // float tramH    = 0.0006 + 0.0009 * hash11(tramT * 91.37);
    // float tramOn   = step(0.94, hash11(tramT * 157.31));
    // float tramAlpha = 0.5 + 0.5 * hash11(tramT * 37.1);
    // filmVal = max(filmVal, tramOn * tramAlpha * (1.0 - step(tramH, abs(uv.y - tramY))));

    // ========================================================================
    // 11. DUST PARTICLES, MOLD SPOTS
    // ========================================================================

    // Dark dust specks
    float dustT = floor(time * 8.0);
    for (int d = 0; d < 8; d++) {
        float ds = dustT * 17.31 + float(d) * 31.73;
        vec2  dp = vec2(hash11(ds), hash11(ds * 2.37));
        float dr = 0.001 + 0.0035 * hash11(ds * 5.11);
        float on = step(0.73, hash11(ds * 11.71));
        filmVal *= 1.0 - on * (1.0 - step(dr, length(uv - dp)));
    }

    // Bright lens-flare specks
    // float specT = floor(time * 11.0);
    // for (int d = 0; d < 4; d++) {
    //     float ds = specT * 23.71 + float(d) * 41.13 + 100.0;
    //     vec2  dp = vec2(hash11(ds), hash11(ds * 3.11));
    //     float dr = 0.0007 + 0.0018 * hash11(ds * 7.31);
    //     float on = step(0.81, hash11(ds * 19.31));
    //     filmVal = max(filmVal, on * (1.0 - step(dr, length(uv - dp))));
    // }

    // // Mold / water-damage and chemical-bleach blobs (GPU expensive)
    // // 4 spots: 2 change at 1.5 fps, 2 persist longer at 0.6 fps
    // // Shape: elliptical with random rotation; ~30% appear as bright burn-through
    // float moldT  = floor(time * 1.5);
    // float moldT2 = floor(time * 0.6);
    // for (int m = 0; m < 4; m++) {
    //     float mt  = (m < 2) ? moldT : moldT2;
    //     float ms  = mt * 97.13 + float(m) * 151.37;
    //     vec2  mPos = vec2(hash11(ms), hash11(ms * 1.7));
    //     float mR   = 0.035 + 0.095 * hash11(ms * 2.3);

    //     // Rotated ellipse for organic shape variety
    //     float mAspect = 0.35 + 1.4 * hash11(ms * 9.1);
    //     float mAngle  = hash11(ms * 9.7) * 3.14159;
    //     float mCos    = cos(mAngle);
    //     float mSin    = sin(mAngle);
    //     vec2  mDelta  = uv - mPos;
    //     vec2  mDRot   = vec2(dot(mDelta, vec2(mCos, -mSin)), dot(mDelta, vec2(mSin, mCos)));
    //     float mDist   = length(mDRot * vec2(1.0, mAspect)) / mR;

    //     // FBM noise boundary with per-spot frequency for shape diversity
    //     float mNoiseF = mix(0.04, 0.10, hash11(ms * 13.1));
    //     float mNoise  = fbm((uv - mPos) * resolution * mNoiseF + vec2(ms * 0.1)) * 0.7;

    //     // Softness: some blobs have sharp industrial edges, some are very diffuse
    //     float mLo  = 0.35 + 0.20 * hash11(ms * 6.3);
    //     float mHi  = mLo  + 0.30 + 0.55 * hash11(ms * 5.7);
    //     float mMask = 1.0 - smoothstep(mLo + mNoise, mHi + mNoise, mDist);

    //     float mOn    = step(0.82, hash11(ms * 3.1));
    //     float mAlpha = 0.15 + 0.55 * hash11(ms * 4.7);
    //     float mType  = hash11(ms * 8.3);  // < 0.7 dark decay, >= 0.7 bright burn
    //     float isDark = step(mType, 0.7);
    //     filmVal *= 1.0 - isDark       * mOn * mAlpha * mMask;
    //     filmVal  = max(filmVal, (1.0 - isDark) * mOn * mAlpha * mMask);
    // }

    // ========================================================================
    // 12. FILM GATE EDGE BURN  (dark bands at frame top / bottom boundary)
    // ========================================================================
    float topBurn = 1.0 - 0.85 * pow(max(1.0 - uv.y * 18.0, 0.0), 2.5);
    float bottomBurn = 1.0 - 0.85 * pow(max(uv.y * 18.0 - 17.0, 0.0), 2.5);
    float edgeBurn = topBurn * bottomBurn;

    // ========================================================================
    // 13. TWO-LAYER BLEND
    // ========================================================================
    // Two-layer blend computed in a single pass (avoids running the full pipeline twice).
    // Each layer differs only in how much of the binary filmVal vs soft luma is mixed.
    float softVersion = clamp(lumaForBlend + grain * 0.10, 0.0, 1.0) * edgeBurn;
    filmVal *= edgeBurn;
    // 0.6 of contrastA and 0.4 of contrastB
    filmVal = (mix(softVersion, filmVal, contrastA)*0.6 + mix(softVersion, filmVal, contrastB)*0.4);

    // ========================================================================
    // 14. VIGNETTE
    // ========================================================================
    vec2  vc = uv * 2.0 - 1.0;
    float vignette = pow(max(1.0 - dot(vc, vc) * 0.5, 0.0), 1.5);
    filmVal *= vignette;

    return vec4(mix(colorDark, colorLight, filmVal), 1.0);
}
