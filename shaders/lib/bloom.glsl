/* MakeUp - bloom.glsl
Bloom functions.

Javier Garduño - GNU Lesser General Public License v3.0
*/

vec3 mipmap_bloom(sampler2D image, vec2 coords, float dither) {
    vec3 blurSample = vec3(0.0);
    vec2 blurRadiusVec = vec2(0.1 * aspectRatioInverse, 0.1);

    // SR: In SR mode, texcoord is scaled to [0, SR_RENDER_SCALE_FACTOR] by SRScaleUV.
    // The bloom source (colortex0) only has valid data in this region [0, scale].
    // Sampling outside this region hits empty/residual data causing white borders.
    // Fix:
    // 1. Scale blur radius by SR_RENDER_SCALE_FACTOR (keep render-UV radius = 0.1)
    // 2. Use Lod=0 (mipmaps mix valid data with empty regions at boundaries)
    // 3. Out-of-bounds samples return 0 (not clamp, which causes edge brightening)
    #if defined(SR_ENABLE) && SR_ENABLE == 1
        #ifndef AFTER_SR
            blurRadiusVec *= SR_RENDER_SCALE_FACTOR;
            float srLod = 0.0;
        #else
            float srLod = softLod;
        #endif
    #else
        float srLod = softLod;
    #endif

    int samplesQuantity = int(BLOOM_SAMPLES);

    vec2 blurRadiusFactor = blurRadiusVec * (1.0 / BLOOM_SAMPLES);
    float n;
    vec2 offset;
    vec2 offset2;
    float ditherShifted;

    for(int i = 0; i < samplesQuantity; i++) {
        ditherShifted = i + dither;
        n = fract(ditherShifted * 1.6180339887) * 6.283185307179586;
        offset = vec2(cos(n), sin(n)) * ditherShifted * blurRadiusFactor;
        offset2 = vec2(-offset.y * 1.25, offset.x * 1.25);

        #if defined(SR_ENABLE) && SR_ENABLE == 1
            #ifndef AFTER_SR
                // SR: Return 0 for out-of-bounds samples instead of clamping.
                // Clamp causes multiple samples to hit the same bright edge pixel,
                // producing white glowing borders at the render region boundary.
                vec2 uv1 = coords + offset;
                vec2 uv2 = coords - offset;
                vec2 uv3 = coords + offset2;
                vec2 uv4 = coords - offset2;
                float srScale = SR_RENDER_SCALE_FACTOR;

                blurSample += (uv1.x >= 0.0 && uv1.x <= srScale && uv1.y >= 0.0 && uv1.y <= srScale)
                    ? texture2DLod(image, uv1, srLod).rgb : vec3(0.0);
                blurSample += (uv2.x >= 0.0 && uv2.x <= srScale && uv2.y >= 0.0 && uv2.y <= srScale)
                    ? texture2DLod(image, uv2, srLod).rgb : vec3(0.0);
                blurSample += (uv3.x >= 0.0 && uv3.x <= srScale && uv3.y >= 0.0 && uv3.y <= srScale)
                    ? texture2DLod(image, uv3, srLod).rgb : vec3(0.0);
                blurSample += (uv4.x >= 0.0 && uv4.x <= srScale && uv4.y >= 0.0 && uv4.y <= srScale)
                    ? texture2DLod(image, uv4, srLod).rgb : vec3(0.0);
            #else
                blurSample += texture2DLod(image, coords + offset, srLod).rgb;
                blurSample += texture2DLod(image, coords - offset, srLod).rgb;
                blurSample += texture2DLod(image, coords + offset2, srLod).rgb;
                blurSample += texture2DLod(image, coords - offset2, srLod).rgb;
            #endif
        #else
            blurSample += texture2DLod(image, coords + offset, srLod).rgb;
            blurSample += texture2DLod(image, coords - offset, srLod).rgb;
            blurSample += texture2DLod(image, coords + offset2, srLod).rgb;
            blurSample += texture2DLod(image, coords - offset2, srLod).rgb;
        #endif
    }

    blurSample /= (BLOOM_SAMPLES * 4.0);

    return blurSample;
}
