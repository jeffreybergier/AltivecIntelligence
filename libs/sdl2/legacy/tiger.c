/* Default playback for 10.4. Audio Queues require 10.5, AudioComponent 10.6.
 * Use the Component Manager and an interleaved, native-endian Audio Unit.
 * SDL handles application format conversion and queued/callback dispatch. */
#include "../SDL_internal.h"
#include "SDL_audio.h"
#include "SDL_sysaudio.h"
#include <CoreServices/CoreServices.h>
#include <AudioUnit/AudioUnit.h>

struct SDL_PrivateAudioData {
  AudioUnit unit;
  Uint32 offset;
  SDL_bool initialized;
};

/* The hardware slice and SDL callback sizes need not agree. Consume whole SDL
 * blocks into the preallocated work buffer, retaining leftovers between calls.
 * We never change the rate, so conversion produces one frame per input frame. */
static void fill(SDL_AudioDevice *device, Uint8 *dst, Uint32 bytes)
{
  SDL_AudioSpec *app = &device->callbackspec;
  Uint32 *offset = &device->hidden->offset;
  const Uint32 block = device->spec.size;
  Uint8 *work = device->work_buffer;
  while (bytes) {
    Uint32 count;
    if (*offset == block) {
      app->callback(app->userdata, work, app->size);
      if (device->stream &&
          (SDL_AudioStreamPut(device->stream, work, app->size) < 0 ||
           SDL_AudioStreamGet(device->stream, work, block) != (int)block)) {
        SDL_AudioStreamClear(device->stream);
        return; /* The output was pre-silenced. */
      }
      *offset = 0;
    }
    count = SDL_min(bytes, block - *offset);
    SDL_memcpy(dst, work + *offset, count);
    *offset += count;
    dst += count;
    bytes -= count;
  }
}

static OSStatus render(void *context, AudioUnitRenderActionFlags *flags,
                       const AudioTimeStamp *time, UInt32 bus, UInt32 frames,
                       AudioBufferList *buffers)
{
  SDL_AudioDevice *device = context;
  AudioBuffer *out = buffers->mBuffers;
  (void)flags;
  (void)time;
  (void)bus;
  if (buffers->mNumberBuffers != 1 || !out->mData ||
      frames > out->mDataByteSize / 4) return paramErr;
  SDL_memset(out->mData, 0, frames * 4);
  SDL_LockMutex(device->mixer_lock);
  if (!SDL_AtomicGet(&device->paused) && SDL_AtomicGet(&device->enabled)) {
    fill(device, out->mData, frames * 4);
  }
  SDL_UnlockMutex(device->mixer_lock);
  return noErr;
}

/* SDL calls CloseDevice even after a failed OpenDevice if hidden is set. */
static void close_output(SDL_AudioDevice *device)
{
  struct SDL_PrivateAudioData *data = device->hidden;
  if (data->initialized) {
    AudioOutputUnitStop(data->unit);
    AudioUnitUninitialize(data->unit);
  }
  if (data->unit) CloseComponent(data->unit);
  SDL_free(data);
  device->hidden = NULL;
}

static int open_output(SDL_AudioDevice *device, const char *name)
{
  ComponentDescription desc = { kAudioUnitType_Output,
    kAudioUnitSubType_DefaultOutput, kAudioUnitManufacturer_Apple, 0, 0 };
  Component component = FindNextComponent(NULL, &desc);
  AudioStreamBasicDescription format;
  AURenderCallbackStruct callback = { render, device };
  struct SDL_PrivateAudioData *data;
  OSStatus status;
  (void)name;
  if (!component) return SDL_SetError("CoreAudio: no default output unit");
  data = device->hidden = SDL_calloc(1, sizeof(*data));
  if (!data) return SDL_OutOfMemory();
  device->spec.format = AUDIO_S16SYS;
  device->spec.channels = 2;
  SDL_CalculateAudioSpec(&device->spec);
  data->offset = device->spec.size;
  SDL_zero(format);
  format.mSampleRate = device->spec.freq;
  format.mFormatID = kAudioFormatLinearPCM;
  format.mFormatFlags = kAudioFormatFlagsNativeEndian |
    kAudioFormatFlagIsPacked | kAudioFormatFlagIsSignedInteger;
  format.mFramesPerPacket = 1;
  format.mChannelsPerFrame = 2;
  format.mBitsPerChannel = 16;
  format.mBytesPerPacket = format.mBytesPerFrame = 4;

  status = OpenAComponent(component, &data->unit);
  if (!status) status = AudioUnitSetProperty(data->unit,
    kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, 0,
    &format, sizeof(format));
  if (!status) status = AudioUnitSetProperty(data->unit,
    kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0,
    &callback, sizeof(callback));
  if (!status) status = AudioUnitInitialize(data->unit);
  if (!status) {
    data->initialized = SDL_TRUE;
    status = AudioOutputUnitStart(data->unit);
  }
  return status ? SDL_SetError("CoreAudio: default output (%d)", (int)status) : 0;
}

static SDL_bool init(SDL_AudioDriverImpl *impl)
{
  impl->OpenDevice = open_output;
  impl->CloseDevice = close_output;
  impl->OnlyHasDefaultOutputDevice = SDL_TRUE;
  impl->ProvidesOwnCallbackThread = SDL_TRUE;
  impl->SupportsNonPow2Samples = SDL_TRUE;
  return SDL_TRUE;
}

AudioBootStrap COREAUDIO_bootstrap = { "coreaudio", "CoreAudio", init, SDL_FALSE };
