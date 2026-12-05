#include "jop_gaussian.fx"
#define MAX_KERNEL_RADIUS 10 // Adjust based on performance
// Double DoG Edge Detection Shader
sampler2D sScene;  // Scene color texture

struct DogInputs {
    float sigmaC;
    float sigmaE;  // Standard deviation for ETF blur
    float sigmaM; // Standard deviation for edge-aligned blur
    float threshold;
    float phi; // Hyperbolic tangent function sharpness
};

// Convert to grayscale before applying Sobel filter
float L(float3 color) {
    return dot(color, float3(0.299, 0.587, 0.114));
}

// Compute Sobel Gradients
float2 ComputeSobel(float2 uv, sampler2D sTex, float2 texelSize) {
    float Gx = (
          L(tex2D(sTex, uv + float2(-texelSize.x, -texelSize.y)).rgb) *  1.0 +
          L(tex2D(sTex, uv + float2(-texelSize.x,  0)).rgb)          *  2.0 +
          L(tex2D(sTex, uv + float2(-texelSize.x,  texelSize.y)).rgb) *  1.0 +
         -L(tex2D(sTex, uv + float2(texelSize.x, -texelSize.y)).rgb) *  1.0 +
         -L(tex2D(sTex, uv + float2(texelSize.x,  0)).rgb)          *  2.0 +
         -L(tex2D(sTex, uv + float2(texelSize.x,  texelSize.y)).rgb) *  1.0
    );

    float Gy = (
          L(tex2D(sTex, uv + float2(-texelSize.x, -texelSize.y)).rgb) *  1.0 +
          L(tex2D(sTex, uv + float2(0, -texelSize.y)).rgb)          *  2.0 +
          L(tex2D(sTex, uv + float2(texelSize.x, -texelSize.y)).rgb) *  1.0 +
         -L(tex2D(sTex, uv + float2(-texelSize.x, texelSize.y)).rgb) *  1.0 +
         -L(tex2D(sTex, uv + float2(0, texelSize.y)).rgb)          *  2.0 +
         -L(tex2D(sTex, uv + float2(texelSize.x, texelSize.y)).rgb) *  1.0
    );

    return normalize(float2(Gx, Gy));
}

// Compute the Edge Tangent Flow (ETF)
float2 ComputeEdgeTangentFlow(float2 uv, sampler2D sTex, float2 texelSize, float sigmaC) {
    // Compute image gradients
    float2 gradient = ComputeSobel(uv, sTex, texelSize);

    // Compute structure tensor components
    float Jxx = gradient.x * gradient.x;
    float Jyy = gradient.y * gradient.y;
    float Jxy = gradient.x * gradient.y;

    // Apply Gaussian blur to smooth structure tensor
    Jxx = GaussianBlurV(uv, sTex, sigmaC, texelSize).r;
    Jyy = GaussianBlurV(uv, sTex, sigmaC, texelSize).g;
    Jxy = GaussianBlurV(uv, sTex, sigmaC, texelSize).b;

    // Compute eigenvalues
    float lambda1 = 0.5 * (Jxx + Jyy + sqrt((Jxx - Jyy) * (Jxx - Jyy) + 4.0 * Jxy * Jxy));

    // Compute dominant eigenvector (edge flow direction)
    float2 flow = normalize(float2(Jxx - lambda1, Jxy));

    return flow;
}

// Apply a 1D Gaussian blur along the Edge Tangent Flow
float4 GaussianBlurETF(float2 uv, sampler2D sTex, float2 texelSize, float2 flowDir, float sigmaE) {
    int kernelRadius = max(1, floor(sigmaE * 2.45));

    float3 col = tex2D(sTex, uv).rgb;
    float kernelSum = 1.0;

    for (int i = 1; i <= min(kernelRadius, MAX_KERNEL_RADIUS); i++) {
        float weight = exp(-0.5 * (i / sigmaE) * (i / sigmaE));

        float2 offset = flowDir * i * texelSize;
        col += tex2D(sTex, uv + offset).rgb * weight;
        col += tex2D(sTex, uv - offset).rgb * weight;
        kernelSum += 2.0 * weight;
    }

    return float4(col / kernelSum, 1.0);
}

float3 LineIntegralConvolution(float2 uv, sampler2D sTex, float3 dog, float2 texelSize, float2 flowDir, float sigma) {
    int kernelRadius = max(1, floor(sigma * 2.45));
    float3 col = dog;
    float weightSum = 1.0;

    float2 stepSize = normalize(flowDir) * texelSize; // Step along the ETF

    // Integrate in both forward and backward directions
    for (int i = 1; i <= min(kernelRadius, MAX_KERNEL_RADIUS); i++) {
        float weight = exp(-0.5 * (i / sigma) * (i / sigma));

        float2 forwardUV = uv + stepSize * i;
        float2 backwardUV = uv - stepSize * i;

        float3 forwardSample = tex2D(sTex, forwardUV).rgb;
        float3 backwardSample = tex2D(sTex, backwardUV).rgb;

        col += forwardSample * weight;
        col += backwardSample * weight;
        weightSum += 2.0 * weight;
    }

    return col / weightSum;
}


float DoGEdgeDetectionETF(float2 uv, sampler2D sTex, float2 texelSize, DogInputs inputs) {
    // Compute Edge Tangent Flow (ETF) direction
    float2 flowDir = ComputeEdgeTangentFlow(uv, sTex, texelSize, inputs.sigmaC);

    // Apply ETF-guided Gaussian blur to get DoG edges
    float3 blur1 = GaussianBlurETF(uv, sTex, texelSize, flowDir, inputs.sigmaC).rgb;
    float3 blur2 = GaussianBlurETF(uv, sTex, texelSize, flowDir, inputs.sigmaE).rgb;

    // Compute Difference of Gaussians (DoG)
    float3 dog = blur1 - blur2;

    // Apply Line Integral Convolution (LIC) to DoG result
    float3 licBlurredDoG = LineIntegralConvolution(uv, sTex, dog, texelSize, flowDir, inputs.sigmaM);

    // Convert to edge strength (grayscale)
    float edgeStrength = length(licBlurredDoG);

    // Apply hyperbolic tangent function for smooth thresholding
    float output = 1.0 + tanh(inputs.phi * (edgeStrength - inputs.threshold));

    return lerp(0, 1, edgeStrength > inputs.threshold);
}
