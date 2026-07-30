#include "/lib/config.glsl"
#include "/lib/sr_ndc.glsl"

#ifdef DOF
    const bool colortex1MipmapEnabled = true;
#endif

#ifdef BLOOM
    const bool colortex0MipmapEnabled = true;
#endif

/* Uniforms */

uniform sampler2D colortex1;
uniform sampler2D colortex0;
uniform float aspectRatioInverse;

#ifdef DOF
    uniform float centerDepthSmooth;
    uniform float pixelSizeX;
    uniform float pixelSizeY;
    uniform float viewWidth;
    uniform float viewHeight;
    uniform float fovYInverse;
#endif

#ifdef BLOOM
    uniform float softLod;
#endif

/* Ins / Outs */

varying vec2 texcoord;

#ifdef BLOOM
    #include "/lib/bloom.glsl"
#endif

/* Utility functions */

#if defined BLOOM || defined DOF
    #include "/lib/dither.glsl"
#endif

#ifdef DOF
    #include "/lib/blur.glsl"
#endif

// MAIN FUNCTION ------------------

void main() {
    gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
    texcoord = gl_MultiTexCoord0.xy;

    // SR: Scale vertex position and texcoord to render in the bottom-left quadrant
    ApplySRScale(gl_Position);
    texcoord = SRScaleUV(texcoord);
}
