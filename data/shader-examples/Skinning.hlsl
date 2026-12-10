// entry: main  profile: ps_2_0
// Skinning (CoCFix Xbox profile). Inputs as written by the skinning vertex shaders.
#ifndef SIGNED_NDL
#define SIGNED_NDL 1
#define SPECULAR 1
#define SPEC_POWER 16.0
#define SPEC_STRENGTH 1.0
#define OVERBRIGHT 1.0
#define HAS_SPEC 0
#define HAS_DAMAGE 0
#endif
sampler2D sDiffuse : register(s0);
sampler2D sNormal  : register(s1);
sampler2D sDamage  : register(s2);
float4 cAmbient     : register(c0);
float4 cNormalTweak : register(c3);

struct PSIn {
    float2 uv0      : TEXCOORD0;   // diffuse
    float2 uv1      : TEXCOORD1;   // normal map
    float2 uv2      : TEXCOORD2;   // damage
    float3 halfVec  : TEXCOORD3;   // biased half vector
    float4 light    : COLOR0;      // biased light in tangent space, .a = alpha
    float4 lightClr : COLOR1;      // light colour, .a = overbright
};

float4 main(PSIn i) : COLOR
{
    float4 nm = tex2D(sNormal, i.uv1);
    float3 N = (nm.a * cNormalTweak.rgb + nm.rgb) * 2 - 1;
    float ndl = dot(i.light.rgb * 2 - 1, N);
#if !SIGNED_NDL
    ndl = saturate(ndl);
#endif
    float3 d = ndl * i.lightClr.rgb;
    d += d * i.lightClr.a * OVERBRIGHT;
    d += cAmbient.rgb;
#if HAS_DAMAGE
    d = saturate(saturate(d) + (tex2D(sDamage, i.uv2).rgb * 2 - 1));
#endif
    float3 col = tex2D(sDiffuse, i.uv0).rgb * d;
#if HAS_SPEC && SPECULAR
    col += pow(saturate(dot(i.halfVec * 2 - 1, N)), SPEC_POWER) * nm.a * SPEC_STRENGTH;
#endif
    return float4(col, i.light.a);
}
