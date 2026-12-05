#include "jop_common.fx"


texture lastshader;
sampler sLastShader = sampler_state {
    texture = <lastshader>;
    minfilter = linear;
    magfilter = linear;
    addressu = clamp;
    addressv = clamp;
};

// Calculate viewport bounds (duplicated from jop_window.fx)
void GetViewportBounds(out float minX, out float maxX, out float minY, out float maxY)
{
    float screenRatio = screen_width / screen_height;
    float new_width;
    float new_height;

    // Check if the screen has a wider or taller aspect ratio than the given width and height
    if (aspectRatio < screenRatio) {
        // If the screen is wider than the given width and height, the rectangle should stretch to the width of the screen
        new_width = 1;
        new_height = 1 / (aspectRatio * screenRatio);
    } else {
        // If the screen is taller than the given width and height, the rectangle should stretch to the height of the screen
        new_width = aspectRatio * screenRatio;
        new_height = 1;
    }

    // Scale down so it doesn't take up the entire screen
    new_width = new_width * view_port_size;
    new_height = new_height * view_port_size;

    // Calculate the center of the screen
    float2 center = float2(0.5, 0.5);

    // Calculate the minimum and maximum x and y values for the rectangle
    minX = center.x - new_width / 2;
    maxX = center.x + new_width / 2;
    minY = center.y - new_height / 2;
    maxY = center.y + new_height / 2;
}

float4 prescale(float2 tex : TEXCOORD0) : COLOR0
{
    float minX, maxX, minY, maxY;
    GetViewportBounds(minX, maxX, minY, maxY);

    // Calculate viewport dimensions in normalized coordinates [0-1]
    float viewport_width_norm = maxX - minX;
    float viewport_height_norm = maxY - minY;

    // Calculate viewport dimensions in pixels
    float viewport_width_px = viewport_width_norm * screen_width;
    float viewport_height_px = viewport_height_norm * screen_height;

    // Calculate uniform scale factor (minimum to ensure both dimensions fit)
    float scale = min(canvas_width / viewport_width_px, canvas_height / viewport_height_px);

    // Calculate target dimensions (size of the entire downsampled screen)
    float target_width = screen_width * scale;
    float target_height = screen_height * scale;

    // Calculate which block this pixel belongs to (in target resolution)
    float2 block_index = floor(tex * float2(target_width, target_height));

    // Clamp to prevent extra columns/rows due to floating point precision
    block_index = min(block_index, float2(target_width - 1, target_height - 1));

    // Calculate the center of the block in normalized coordinates
    float2 block_center_norm = (block_index + 0.5) / float2(target_width, target_height);

    // Sample from the block center
    return tex2D(sLastShader, block_center_norm);
}

technique T0 < string MGEinterface = "MGE XE 0"; string category = "final"; int priorityAdjust = 1000; >
{
    pass p0 { PixelShader = compile ps_3_0 prescale(); }
}
