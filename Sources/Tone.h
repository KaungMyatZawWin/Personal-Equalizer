#include <math.h>

typedef struct {
    float low[2], high[2], a, b, smooth, bass, treble, envelope, release;
    float woofer;
    double pole, damping, scale, z1[2], z2[2];
} Tone;

static inline Tone makeTone(double rate) {
    double lo = tan(M_PI * 150 / rate), hi = tan(M_PI * 4500 / rate);
    // Unity band-pass at 60 Hz with the original +6 dB preset width. Keep the resonator in double precision.
    double omega = 2*M_PI*60/rate, amplitude = pow(10,6.0/40);
    double alpha = sin(omega)/2, norm = 1 + alpha/amplitude;
    return (Tone){.pole = 2*cos(omega)/norm, .damping = (1-alpha/amplitude)/norm,
        .scale = alpha/amplitude/norm,
        .a = lo/(1+lo), .b = hi/(1+hi),
        .smooth = 1-exp(-1/(rate*.012)), .release = exp(-1/(rate*.09))};
}

// Bilinear one-pole shelves in parallel with the dry signal.
static inline float lowpass(float x, float *state, float coefficient) {
    float delta = (x - *state) * coefficient;
    float y = *state + delta;
    *state = y + delta;
    return y;
}

static inline void processFrame(Tone *t, float *frame, float bass, float treble, float woofer) {
    t->woofer += (woofer - t->woofer) * t->smooth;
    t->bass += (bass - t->bass) * t->smooth;
    t->treble += (treble - t->treble) * t->smooth;
    for (int c=0; c<2; c++) {
        float x = frame[c];
        float low = lowpass(x, &t->low[c], t->a);
        float high = x - lowpass(x, &t->high[c], t->b);
        // Keep the band-pass state warm and fade only its contribution.
        float dry = x + (t->bass * low + t->treble * high);
        double band = t->scale * dry + t->z1[c];
        t->z1[c] = t->pole * band + t->z2[c];
        t->z2[c] = -t->scale * dry - t->damping * band;
        frame[c] = dry + t->woofer * band;
    }
    // Linked peak limiter preserves the stereo balance.
    float peak = fmaxf(fabsf(frame[0]), fabsf(frame[1]));
    t->envelope = fmaxf(peak, t->envelope * t->release);
    float gain = 1 / fmaxf(1, t->envelope);
    frame[0] *= gain;
    frame[1] *= gain;
}
