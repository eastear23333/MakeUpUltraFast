/* MakeUp - SR (Super Resolution) NDC utilities
   Provides functions for rendering to the bottom-left quadrant when SR is enabled.
   When SR_RENDER_SCALE_FACTOR = 0.5, the render region is 960x540 in a 1920x1080 buffer.

   Key invariant: ApplySRScale MUST be called BEFORE TAA jitter in vertex shaders.
   This ensures the jitter magnitude is not scaled by SR_RENDER_SCALE_FACTOR.
*/

#ifndef SR_NDC_GLSL
#define SR_NDC_GLSL

/* SR_RENDER_SCALE_FACTOR is injected by the SR mod (default 1.0 when SR is off).
   0.5 means render at half resolution in the bottom-left quadrant. */
#ifndef SR_RENDER_SCALE_FACTOR
    #define SR_RENDER_SCALE_FACTOR 1.0
#endif

/* ApplySRScale: Scales gl_Position to map the full screen [-1,1] NDC to the
   bottom-left quadrant [-1, 0]. This makes the renderer output only to the
   region that SR will capture for upscaling.

   For scale S: new_ndc = old_ndc * S - (1 - S)
   For S=0.5: [-1,1] -> [-1, 0]

   In clip space (before perspective divide):
   position.xy = position.xy * S - (1 - S) * position.w

   Call this BEFORE TAA jitter application. */
void ApplySRScale(inout vec4 position) {
    #if defined(SR_ENABLE) && SR_ENABLE == 1
        #ifndef AFTER_SR
            position.xy = position.xy * SR_RENDER_SCALE_FACTOR
                        - (1.0 - SR_RENDER_SCALE_FACTOR) * position.w;
        #endif
    #endif
}

/* SRScaleUV: Scales a UV coordinate to sample from the bottom-left render region.
   When the render region is [0, 0.5] in the full buffer, this converts
   a full-screen UV [0,1] to [0, 0.5].

   Use this in PRE-SR composite/deferred vertex shaders to adjust texcoord
   so fragment shaders read from the correct region of gbuffer textures. */
vec2 SRScaleUV(vec2 uv) {
    #if defined(SR_ENABLE) && SR_ENABLE == 1
        #ifndef AFTER_SR
            return uv * SR_RENDER_SCALE_FACTOR;
        #endif
    #endif
    return uv;
}

/* SRFragCoordToUV: Converts gl_FragCoord to a UV in render space [0,1].
   In SR mode, gl_FragCoord is in the bottom-left quadrant [0, renderWidth].
   This converts it to [0, 1] over the render region.

   pixelSize is vec2(pixelSizeX, pixelSizeY) = vec2(1.0/viewWidth, 1.0/viewHeight).

   Use this in PRE-SR fragment shaders when you need render-space UV from
   gl_FragCoord (e.g., for view direction reconstruction). */
vec2 SRFragCoordToUV(vec2 fragCoord, vec2 pixelSize) {
    #if defined(SR_ENABLE) && SR_ENABLE == 1
        #ifndef AFTER_SR
            return fragCoord * pixelSize / SR_RENDER_SCALE_FACTOR;
        #endif
    #endif
    return fragCoord * pixelSize;
}

/* SRConvertToRenderUV: Converts a texcoord (which is already scaled to [0, scale]
   by SRScaleUV in the vertex shader) back to render UV [0, 1].
   Use this in fragment shaders when you need render-space UV for reprojection. */
vec2 SRConvertToRenderUV(vec2 texCoord) {
    #if defined(SR_ENABLE) && SR_ENABLE == 1
        #ifndef AFTER_SR
            return texCoord / SR_RENDER_SCALE_FACTOR;
        #endif
    #endif
    return texCoord;
}

/* SREarlyExit: Discards fragments outside the SR render region.
   This is a safety measure for fragment shaders that might receive fragments
   outside the intended render area due to interpolation or rasterization rules.
   Requires viewWidth and viewHeight uniforms to be declared. */
void SREarlyExit(float viewW, float viewH) {
    #if defined(SR_ENABLE) && SR_ENABLE == 1
        #ifndef AFTER_SR
            if (gl_FragCoord.x >= viewW * SR_RENDER_SCALE_FACTOR ||
                gl_FragCoord.y >= viewH * SR_RENDER_SCALE_FACTOR) {
                discard;
            }
        #endif
    #endif
}

#endif /* SR_NDC_GLSL */
