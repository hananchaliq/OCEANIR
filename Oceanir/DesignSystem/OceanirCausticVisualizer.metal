#include <metal_stdlib>
using namespace metal;

struct CausticUniforms {
    float time;
    float energy;
    float bass;
    float aspect;
};

/// OCEANIR Flagship Bioluminescent Underwater Caustic Shader
fragment float4 oceanirCausticFragment(float4 position [[position]],
                                       constant CausticUniforms &u [[buffer(0)]]) {
    float2 uv = position.xy / max(float2(1080.0, 2340.0), float2(1.0));
    uv.x *= u.aspect;

    float t = u.time * (0.45 + u.energy * 0.35);
    float2 p = uv * 4.2;

    float w1 = sin(p.x * 1.4 + t + sin(p.y * 1.8 - t * 0.7));
    float w2 = cos(p.y * 1.6 - t * 0.8 + cos(p.x * 1.3 + t * 0.6));
    float caustic = pow(clamp(0.5 + 0.5 * (w1 * w2), 0.0, 1.0), 3.0);

    float3 deepBase = float3(0.024, 0.041, 0.070);
    float3 cyanGlow = float3(0.220, 0.851, 0.961);
    float3 goldShimmer = float3(0.922, 0.753, 0.439);

    float3 col = deepBase
        + cyanGlow * caustic * (0.18 + u.energy * 0.24)
        + goldShimmer * pow(caustic, 2.0) * (0.06 + u.bass * 0.14);

    return float4(col, 1.0);
}
