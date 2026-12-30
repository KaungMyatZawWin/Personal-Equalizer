#import "Engine.h"
#import "Tone.h"
#import <CoreAudio/CoreAudio.h>
#import <CoreAudio/AudioHardwareTapping.h>
#import <CoreAudio/CATapDescription.h>
#include <stdatomic.h>
#include <unistd.h>

typedef struct {
    Tone tone;
    _Atomic(float) bass, treble, woofer;
    atomic_bool invalid;
} Render;

static OSStatus render(AudioDeviceID device, const AudioTimeStamp *now,
    const AudioBufferList *in, const AudioTimeStamp *itime,
    AudioBufferList *out, const AudioTimeStamp *otime, void *context) {
    Render *r = context;
    // The private stereo tap follows the physical device's streams.
    if (!in->mNumberBuffers || !out->mNumberBuffers) goto invalid;
    const AudioBuffer *src = &in->mBuffers[in->mNumberBuffers-1];
    AudioBuffer *dst = &out->mBuffers[0];
    if (!src->mData || !dst->mData || src->mNumberChannels != 2 ||
        dst->mNumberChannels != 2 || src->mDataByteSize != dst->mDataByteSize) goto invalid;
    float *input = src->mData, *output = dst->mData;
    float bass = r->bass, treble = r->treble, woofer = r->woofer;
    for (UInt32 i=0; i<src->mDataByteSize/sizeof(float)/2; i++) {
        float frame[] = {input[2*i], input[2*i+1]};
        processFrame(&r->tone, frame, bass, treble, woofer);
        output[2*i] = frame[0];
        output[2*i+1] = frame[1];
    }
    return noErr;
invalid:
    r->invalid = true;
    return noErr;
}

static OSStatus readProperty(AudioObjectID id, UInt32 selector, void *data, UInt32 size) {
    AudioObjectPropertyAddress key = {selector,kAudioObjectPropertyScopeGlobal,0};
    return AudioObjectGetPropertyData(id,&key,0,NULL,&size,data);
}
#define READ(obj,key,var) readProperty(obj,key,&var,sizeof(var))
#define CHECK(call) do { OSStatus err = (call); if (err) { [self stop]; return err; } } while(0)

@implementation Engine {
    AudioObjectID tap, aggregate, output;
    AudioDeviceIOProcID proc;
    Render state;
    Float64 rate;
}
- (void)setBass:(float)bass treble:(float)treble woofer:(float)woofer {
    state.woofer = powf(10,woofer/20)-1;
    state.bass = powf(10,bass/20)-1;
    state.treble = powf(10,treble/20)-1;
}
- (int)start {
    [self stop];
    CHECK(READ(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice,output));
    CFStringRef name = NULL;
    CHECK(READ(output,kAudioDevicePropertyDeviceUID,name));
    NSString *uid = CFBridgingRelease(name);
    if (!uid) return -1;
    CHECK(READ(output,kAudioDevicePropertyNominalSampleRate,rate));
    if (rate < 16000) return -2;

    pid_t pid = getpid();
    AudioObjectID own = 0;
    UInt32 size = sizeof(own);
    AudioObjectPropertyAddress key = {kAudioHardwarePropertyTranslatePIDToProcessObject,kAudioObjectPropertyScopeGlobal,0};
    CHECK(AudioObjectGetPropertyData(kAudioObjectSystemObject,&key,sizeof(pid),&pid,&size,&own));
    if (!own) return -3;
    CATapDescription *desc = [[CATapDescription alloc] initStereoGlobalTapButExcludeProcesses:@[@(own)]];
    desc.name = @"Equalizer";
    desc.privateTap = YES;
    desc.muteBehavior = CATapMutedWhenTapped;
    CHECK(AudioHardwareCreateProcessTap(desc,&tap));
    NSDictionary *config = @{
        @kAudioAggregateDeviceNameKey: @"Equalizer",
        @kAudioAggregateDeviceUIDKey: NSUUID.UUID.UUIDString,
        @kAudioAggregateDeviceIsPrivateKey: @YES,
        @kAudioAggregateDeviceMainSubDeviceKey: uid,
        @kAudioAggregateDeviceSubDeviceListKey: @[@{@kAudioSubDeviceUIDKey:uid}],
        @kAudioAggregateDeviceTapAutoStartKey: @YES,
        @kAudioAggregateDeviceTapListKey: @[@{
            @kAudioSubTapUIDKey: desc.UUID.UUIDString,
            @kAudioSubTapDriftCompensationKey: @YES}]
    };
    CHECK(AudioHardwareCreateAggregateDevice((__bridge CFDictionaryRef)config,&aggregate));
    AudioStreamBasicDescription format;
    key = (AudioObjectPropertyAddress){kAudioDevicePropertyStreamFormat,kAudioObjectPropertyScopeOutput,1};
    size = sizeof(format);
    CHECK(AudioObjectGetPropertyData(aggregate,&key,0,NULL,&size,&format));
    if (format.mChannelsPerFrame != 2 || format.mBytesPerFrame != 8 ||
        !(format.mFormatFlags & kAudioFormatFlagIsFloat)) {
        [self stop];
        return -2;
    }
    state.tone = makeTone(rate);
    state.invalid = false;
    CHECK(AudioDeviceCreateIOProcID(aggregate,render,&state,&proc));
    CHECK(AudioDeviceStart(aggregate,proc));
    return 0;
}
- (BOOL)routeChanged {
    AudioObjectID current = 0;
    Float64 hz = 0;
    return state.invalid || READ(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice,current)
        || current != output || READ(output,kAudioDevicePropertyNominalSampleRate,hz) || hz != rate;
}
- (void)stop {
    if (proc) {
        AudioDeviceStop(aggregate,proc);
        AudioDeviceDestroyIOProcID(aggregate,proc);
        proc = NULL;
    }
    if (aggregate) { AudioHardwareDestroyAggregateDevice(aggregate); aggregate = 0; }
    if (tap) { AudioHardwareDestroyProcessTap(tap); tap = 0; }
}
- (void)dealloc { [self stop]; }
@end
