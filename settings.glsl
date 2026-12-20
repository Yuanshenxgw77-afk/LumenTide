// LumenTide 1.2 | quality controls
#define CLOUD_STEPS 12 // [6 8 12 18 24]
#define CLOUD_COVER 0.48 // [0.32 0.42 0.48 0.53 0.58 0.63 0.70]
#define CLOUD_HEIGHT 208.0 // [144.0 176.0 208.0 240.0 288.0 336.0]
#define REFLECT_STEPS 16 // [0 8 12 16 24 32 48]
#define ICE_REFLECTION 0.82 // [0.70 0.75 0.80 0.82 0.85 0.90 0.95 1.00]
#define BLOCK_REFLECTION 1.00 // [0.0 0.40 0.65 0.80 1.00 1.25 1.50 2.00]
#define GLASS_REFLECTION 1.00 // [0.0 0.40 0.65 0.80 1.00 1.25 1.50 2.00]
#define AO_SAMPLES 5 // [0 3 5 8 12]
#define SHAFT_STEPS 5 // [0 3 5 8 12]
#define SHADOW_TAPS 5 // [1 5 9]
#define NIGHT_FILL 1.00 // [0.65 0.80 1.00 1.20 1.45 1.70]
#define WATER_RANGE 72.0 // [32.0 48.0 64.0 72.0 96.0 128.0]
#define WAVE_SCALE 1.00 // [0.0 0.45 0.70 1.00 1.30 1.65]
#define PUDDLES 1.00 // [0.0 0.50 0.75 1.00 1.25 1.50]
#define WIND 1.00 // [0.0 0.50 1.00 1.50 2.00]
#define BLOOM 0.16 // [0.0 0.08 0.12 0.16 0.22 0.30]
#define EXPOSURE 1.00 // [0.75 0.85 1.00 1.10 1.20 1.35]
#define SATURATION 1.04 // [0.85 0.95 1.00 1.04 1.10 1.20]
#define EDGE_AA
#define AURORA
#define CAUSTICS
#define HAND_LIGHT
#ifdef OVERWORLD
const int shadowMapResolution = 1536; // [512 1024 1536 2048 3072 4096]
const float shadowDistance = 96.0; // [48.0 64.0 96.0 128.0 160.0]
const float sunPathRotation = -24.0;
#endif
