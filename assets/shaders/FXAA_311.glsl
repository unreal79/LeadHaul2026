/*
 * NVIDIA FXAA 3.11 by TIMOTHY LOTTES
 * Love2D GLSL port using the PC Quality preset 12.
 * Original source:
 * https://github.com/NVIDIAGameWorks/D3DSamples/blob/master/samples/FXAA/src/FXAA3_11.h
 * (https://github.com/GameTechDev/CMAA2/blob/master/Projects/CMAA2/FXAA/Fxaa3_11.h)
 *
 * Copyright (c) 2014, NVIDIA CORPORATION. All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions
 * are met:
 *  * Redistributions of source code must retain the above copyright
 *    notice, this list of conditions and the following disclaimer.
 *  * Redistributions in binary form must reproduce the above copyright
 *    notice, this list of conditions and the following disclaimer in the
 *    documentation and/or other materials provided with the distribution.
 *  * Neither the name of NVIDIA CORPORATION nor the names of its
 *    contributors may be used to endorse or promote products derived
 *    from this software without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS ``AS IS'' AND ANY
 * EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR
 * PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR
 * CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
 * EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
 * PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
 * PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY
 * OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
 * (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
 * OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
 */

extern vec2 resolution = vec2(1.0, 1.0);
extern float qualitySubpix = 0.75;
extern float qualityEdgeThreshold = 0.166;
extern float qualityEdgeThresholdMin = 0.0833;

float fxaaLuma(vec3 color) {
    return dot(color, vec3(0.299, 0.587, 0.114));
}

vec4 effect(vec4 color, Image texture, vec2 uv, vec2 screen_coords) {
    vec2 rcpFrame = 1.0 / resolution;
    vec2 posM = uv;
    vec4 rgbM = Texel(texture, posM);

    float lumaM = fxaaLuma(rgbM.rgb);
    float lumaS = fxaaLuma(Texel(texture, posM + vec2(0.0, 1.0) * rcpFrame).rgb);
    float lumaE = fxaaLuma(Texel(texture, posM + vec2(1.0, 0.0) * rcpFrame).rgb);
    float lumaN = fxaaLuma(Texel(texture, posM + vec2(0.0, -1.0) * rcpFrame).rgb);
    float lumaW = fxaaLuma(Texel(texture, posM + vec2(-1.0, 0.0) * rcpFrame).rgb);

    float maxSM = max(lumaS, lumaM);
    float minSM = min(lumaS, lumaM);
    float maxESM = max(lumaE, maxSM);
    float minESM = min(lumaE, minSM);
    float maxWN = max(lumaN, lumaW);
    float minWN = min(lumaN, lumaW);
    float rangeMax = max(maxWN, maxESM);
    float rangeMin = min(minWN, minESM);
    float rangeMaxScaled = rangeMax * qualityEdgeThreshold;
    float range = rangeMax - rangeMin;
    float rangeMaxClamped = max(qualityEdgeThresholdMin, rangeMaxScaled);

    if (range < rangeMaxClamped) {
        return rgbM * color;
    }

    float lumaNW = fxaaLuma(Texel(texture, posM + vec2(-1.0, -1.0) * rcpFrame).rgb);
    float lumaSE = fxaaLuma(Texel(texture, posM + vec2(1.0, 1.0) * rcpFrame).rgb);
    float lumaNE = fxaaLuma(Texel(texture, posM + vec2(1.0, -1.0) * rcpFrame).rgb);
    float lumaSW = fxaaLuma(Texel(texture, posM + vec2(-1.0, 1.0) * rcpFrame).rgb);
    float lumaNS = lumaN + lumaS;
    float lumaWE = lumaW + lumaE;
    float subpixRcpRange = 1.0 / range;
    float subpixNSWE = lumaNS + lumaWE;
    float edgeHorz1 = (-2.0 * lumaM) + lumaNS;
    float edgeVert1 = (-2.0 * lumaM) + lumaWE;
    float lumaNESE = lumaNE + lumaSE;
    float lumaNWNE = lumaNW + lumaNE;
    float edgeHorz2 = (-2.0 * lumaE) + lumaNESE;
    float edgeVert2 = (-2.0 * lumaN) + lumaNWNE;
    float lumaNWSW = lumaNW + lumaSW;
    float lumaSWSE = lumaSW + lumaSE;
    float edgeHorz4 = (abs(edgeHorz1) * 2.0) + abs(edgeHorz2);
    float edgeVert4 = (abs(edgeVert1) * 2.0) + abs(edgeVert2);
    float edgeHorz3 = (-2.0 * lumaW) + lumaNWSW;
    float edgeVert3 = (-2.0 * lumaS) + lumaSWSE;
    float edgeHorz = abs(edgeHorz3) + edgeHorz4;
    float edgeVert = abs(edgeVert3) + edgeVert4;

    float subpixNWSWNESE = lumaNWSW + lumaNESE;
    float lengthSign = rcpFrame.x;
    bool horzSpan = edgeHorz >= edgeVert;
    float subpixA = subpixNSWE * 2.0 + subpixNWSWNESE;

    if (!horzSpan) {
        lumaN = lumaW;
    }
    if (!horzSpan) {
        lumaS = lumaE;
    }
    if (horzSpan) {
        lengthSign = rcpFrame.y;
    }

    float subpixB = (subpixA * (1.0 / 12.0)) - lumaM;
    float gradientN = lumaN - lumaM;
    float gradientS = lumaS - lumaM;
    float lumaNN = lumaN + lumaM;
    float lumaSS = lumaS + lumaM;
    bool pairN = abs(gradientN) >= abs(gradientS);
    float gradient = max(abs(gradientN), abs(gradientS));

    if (pairN) {
        lengthSign = -lengthSign;
    }

    float subpixC = clamp(abs(subpixB) * subpixRcpRange, 0.0, 1.0);
    vec2 posB = posM;
    vec2 offNP = vec2(
        horzSpan ? rcpFrame.x : 0.0,
        horzSpan ? 0.0 : rcpFrame.y
    );

    if (!horzSpan) {
        posB.x += lengthSign * 0.5;
    }
    if (horzSpan) {
        posB.y += lengthSign * 0.5;
    }

    vec2 posN = posB - offNP;
    vec2 posP = posB + offNP;
    float subpixD = (-2.0 * subpixC) + 3.0;
    float lumaEndN = fxaaLuma(Texel(texture, posN).rgb);
    float subpixE = subpixC * subpixC;
    float lumaEndP = fxaaLuma(Texel(texture, posP).rgb);

    if (!pairN) {
        lumaNN = lumaSS;
    }

    float gradientScaled = gradient * 0.25;
    float lumaMM = lumaM - lumaNN * 0.5;
    float subpixF = subpixD * subpixE;
    bool lumaMLTZero = lumaMM < 0.0;

    lumaEndN -= lumaNN * 0.5;
    lumaEndP -= lumaNN * 0.5;
    bool doneN = abs(lumaEndN) >= gradientScaled;
    bool doneP = abs(lumaEndP) >= gradientScaled;

    if (!doneN) {
        posN -= offNP * 1.5;
    }
    if (!doneP) {
        posP += offNP * 1.5;
    }

    bool doneNP = (!doneN) || (!doneP);

    if (doneNP) {
        if (!doneN) {
            lumaEndN = fxaaLuma(Texel(texture, posN).rgb) - lumaNN * 0.5;
        }
        if (!doneP) {
            lumaEndP = fxaaLuma(Texel(texture, posP).rgb) - lumaNN * 0.5;
        }
        doneN = abs(lumaEndN) >= gradientScaled;
        doneP = abs(lumaEndP) >= gradientScaled;
        if (!doneN) {
            posN -= offNP * 2.0;
        }
        if (!doneP) {
            posP += offNP * 2.0;
        }

        doneNP = (!doneN) || (!doneP);

        if (doneNP) {
            if (!doneN) {
                lumaEndN = fxaaLuma(Texel(texture, posN).rgb) - lumaNN * 0.5;
            }
            if (!doneP) {
                lumaEndP = fxaaLuma(Texel(texture, posP).rgb) - lumaNN * 0.5;
            }
            doneN = abs(lumaEndN) >= gradientScaled;
            doneP = abs(lumaEndP) >= gradientScaled;
            if (!doneN) {
                posN -= offNP * 4.0;
            }
            if (!doneP) {
                posP += offNP * 4.0;
            }

            doneNP = (!doneN) || (!doneP);

            if (doneNP) {
                if (!doneN) {
                    lumaEndN = fxaaLuma(Texel(texture, posN).rgb) - lumaNN * 0.5;
                }
                if (!doneP) {
                    lumaEndP = fxaaLuma(Texel(texture, posP).rgb) - lumaNN * 0.5;
                }
                doneN = abs(lumaEndN) >= gradientScaled;
                doneP = abs(lumaEndP) >= gradientScaled;
                if (!doneN) {
                    posN -= offNP * 12.0;
                }
                if (!doneP) {
                    posP += offNP * 12.0;
                }
            }
        }
    }

    float dstN = posM.x - posN.x;
    float dstP = posP.x - posM.x;
    if (!horzSpan) {
        dstN = posM.y - posN.y;
        dstP = posP.y - posM.y;
    }

    bool goodSpanN = (lumaEndN < 0.0) != lumaMLTZero;
    bool goodSpanP = (lumaEndP < 0.0) != lumaMLTZero;
    float spanLength = dstP + dstN;
    float spanLengthRcp = 1.0 / spanLength;
    bool directionN = dstN < dstP;
    float dstMin = min(dstN, dstP);
    bool goodSpan = directionN ? goodSpanN : goodSpanP;
    float subpixG = subpixF * subpixF;
    float pixelOffset = (dstMin * -spanLengthRcp) + 0.5;
    float subpixH = subpixG * qualitySubpix;
    float pixelOffsetGood = goodSpan ? pixelOffset : 0.0;
    float pixelOffsetSubpix = max(pixelOffsetGood, subpixH);

    if (!horzSpan) {
        posM.x += pixelOffsetSubpix * lengthSign;
    }
    if (horzSpan) {
        posM.y += pixelOffsetSubpix * lengthSign;
    }

    return Texel(texture, posM) * color;
}
