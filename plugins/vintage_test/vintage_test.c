/* vintage_test -- PLACEHOLDER. Delete this directory (and its plugins.list line, test/lv2_bitexact.sh
 * and the CI greps for it) once the first engine (md) lands.
 *
 * It only exists so the repository's whole pipeline runs end to end before any engine is ported:
 * the out-of-tree plugin dir, amyx's host tests (dsp_so_/dsp_lint_), the LV2 bundle and its TTL
 * checks, the firmware registry and esp-lint, CI. A trivial 8-voice sine instrument: level, attack,
 * release; notes, velocity, pitch bend.
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#include <math.h>
#include <stdio.h>
#include <string.h>
#include "amyx_dsp.h"

#define VT_VOICES 8

enum { P_LEVEL = 0, P_ATTACK, P_RELEASE, P_NUM };

static const amyx_dsp_param_t params[P_NUM] = {
    { "level", "dB", -60.0f, 0.0f, -12.0f, 0, "Out" },
    { "attack", "ms", 1.0f, 2000.0f, 5.0f, 0, "Env" },
    { "release", "ms", 1.0f, 5000.0f, 200.0f, 0, "Env" },
};

static const amyx_dsp_scale_point_t level_points[1] = { { -60.0f, "Off" } };
static const amyx_dsp_param_info_t param_info[P_NUM] = {
    { "Level", "Lvl", level_points, 1 },
    { "Attack", "Atk", NULL, 0 },
    { "Release", "Rel", NULL, 0 },
};

typedef struct {
    uint8_t note, gate, active;
    float vel;
    float phase, inc;   /* cycles per sample, without bend */
    float env;
} vt_voice_t;

typedef struct {
    float sr;
    float val[P_NUM];
    float gain, atk, rel;   /* linear gain, per-sample attack step, per-sample release factor */
    float bend;             /* frequency ratio */
    uint32_t next;          /* round-robin voice steal */
    vt_voice_t v[VT_VOICES];
} vt_t;

static amyx_dsp_mem_req_t vt_mem_req(float sr, uint32_t max_block)
{
    (void)sr; (void)max_block;
    amyx_dsp_mem_req_t r = { sizeof(vt_t), 0 };
    return r;
}

static void vt_update(vt_t *s)
{
    s->gain = s->val[P_LEVEL] <= -60.0f ? 0.0f : powf(10.0f, s->val[P_LEVEL] * 0.05f);
    s->atk = 1.0f / (s->val[P_ATTACK] * 0.001f * s->sr);
    /* -60 dB after the release time */
    s->rel = expf(-6.9078f / (s->val[P_RELEASE] * 0.001f * s->sr));
}

static void vt_set_param(void *mem, uint32_t i, float v)
{
    vt_t *s = (vt_t *)mem;
    if (i >= P_NUM) return;
    if (v < params[i].min) v = params[i].min;
    if (v > params[i].max) v = params[i].max;
    s->val[i] = v;
    vt_update(s);
}

static float vt_get_param(void *mem, uint32_t i)
{
    return i < P_NUM ? ((vt_t *)mem)->val[i] : 0.0f;
}

static void vt_param_str(void *mem, uint32_t i, float v, char *buf, uint32_t len)
{
    (void)mem;
    if (i == P_LEVEL && v <= -60.0f) snprintf(buf, len, "Off");
    else if (i == P_LEVEL) snprintf(buf, len, "%.1f dB", (double)v);
    else snprintf(buf, len, "%.0f ms", (double)v);
}

static int vt_init(void *mem, void *fast_mem, float sr, uint32_t max_block)
{
    (void)fast_mem; (void)max_block;
    vt_t *s = (vt_t *)mem;
    memset(s, 0, sizeof(*s));
    s->sr = sr;
    s->bend = 1.0f;
    for (uint32_t i = 0; i < P_NUM; i++) s->val[i] = params[i].def;
    vt_update(s);
    return 0;
}

static void vt_reset(void *mem)
{
    vt_t *s = (vt_t *)mem;
    memset(s->v, 0, sizeof(s->v));
}

static void vt_note_on(void *mem, uint8_t note, float vel)
{
    vt_t *s = (vt_t *)mem;
    vt_voice_t *v = NULL;
    for (int i = 0; i < VT_VOICES && !v; i++)
        if (s->v[i].active && s->v[i].note == note) v = &s->v[i];   /* retrigger */
    for (int i = 0; i < VT_VOICES && !v; i++)
        if (!s->v[i].active) v = &s->v[i];
    if (!v) {
        v = &s->v[s->next];
        s->next = (s->next + 1) % VT_VOICES;
    }
    if (!v->active) {
        v->phase = 0.0f;
        v->env = 0.0f;
    }
    v->note = note;
    v->vel = vel;
    v->gate = 1;
    v->active = 1;
    v->inc = 440.0f * exp2f(((float)note - 69.0f) / 12.0f) / s->sr;
}

static void vt_note_off(void *mem, uint8_t note)
{
    vt_t *s = (vt_t *)mem;
    for (int i = 0; i < VT_VOICES; i++)
        if (s->v[i].active && s->v[i].note == note) s->v[i].gate = 0;
}

static void vt_all_notes_off(void *mem)
{
    vt_t *s = (vt_t *)mem;
    for (int i = 0; i < VT_VOICES; i++) s->v[i].gate = 0;
}

static void vt_pitch_bend(void *mem, float semitones)
{
    ((vt_t *)mem)->bend = exp2f(semitones / 12.0f);
}

/* sin(2 pi x) for x in [0, 1): Bhaskara-style parabola 4/pi^2 p (pi - |p|) on p in [-pi, pi) with one
 * correction step (~0.1 % error), no libm in process() */
static inline float vt_sin(float x)
{
    float p = (x < 0.5f ? x : x - 1.0f) * 6.2831853f;
    float a = p < 0.0f ? -p : p;
    float q = 0.40528473f * p * (3.1415927f - a);
    return q * (0.775f + 0.225f * (q < 0.0f ? -q : q));
}

static void vt_process(void *mem, amyx_dsp_io_t *io)
{
    vt_t *s = (vt_t *)mem;
    float *l = io->out[AMYX_DSP_OUT_DAC_L], *r = io->out[AMYX_DSP_OUT_DAC_R];
    for (int k = 0; k < VT_VOICES; k++) {
        vt_voice_t *v = &s->v[k];
        if (!v->active) continue;
        const float inc = v->inc * s->bend, g = s->gain * v->vel;
        float ph = v->phase, env = v->env;
        for (uint32_t i = 0; i < io->n; i++) {
            if (v->gate) {
                env += s->atk;
                if (env > 1.0f) env = 1.0f;
            } else {
                env *= s->rel;
                if (env < 1e-4f) env = 0.0f;   /* per sample: the end doesn't depend on the block size */
            }
            const float y = vt_sin(ph) * env * g;
            l[i] += y;
            r[i] += y;
            ph += inc;
            if (ph >= 1.0f) ph -= 1.0f;
        }
        v->phase = ph;
        v->env = env;
        if (!v->gate && env == 0.0f) v->active = 0;
    }
}

static int vt_is_silent(void *mem, uint32_t n)
{
    (void)n;
    const vt_t *s = (const vt_t *)mem;
    for (int k = 0; k < VT_VOICES; k++)
        if (s->v[k].active) return 0;
    return 1;
}

const amyx_dsp_plugin_t amyx_dsp_plugin_vintage_test = {
    .api_version = AMYX_DSP_API_VERSION,
    .name = "vintage_test",
    .description = "amyx-vintage placeholder: 8-voice sine (to be removed once the first engine lands)",
    .license = "GPL-3.0-or-later",
    .version = 0x000100,
    .category = AMYX_DSP_CAT_SYNTH,
    .flags = AMYX_DSP_FLAG_NO_CV_IN,
    .num_params = P_NUM,
    .params = params,
    .mem_req = vt_mem_req,
    .init = vt_init,
    .process = vt_process,
    .reset = vt_reset,
    .set_param = vt_set_param,
    .param_str = vt_param_str,
    .note_on = vt_note_on,
    .note_off = vt_note_off,
    .all_notes_off = vt_all_notes_off,
    .pitch_bend = vt_pitch_bend,
    .get_param = vt_get_param,
    .bus_in = AMYX_DSP_BUS_NONE,
    .bus_out = AMYX_DSP_BUS(AMYX_DSP_OUT_DAC_L) | AMYX_DSP_BUS(AMYX_DSP_OUT_DAC_R),
    .is_silent = vt_is_silent,
    .param_info = param_info,
};
