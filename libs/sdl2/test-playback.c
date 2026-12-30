/* Optional native test, built in place of SDLHello's main.c. See docs/sdl2.md. */
#include <SDL2/SDL.h>
#include <SDL2/SDL2_framerate.h>
#include <SDL2/SDL2_gfxPrimitives.h>
#include <SDL2/SDL2_imageFilter.h>
#include <SDL2/SDL2_rotozoom.h>
#include <stdio.h>

static SDL_atomic_t calls;

static void SDLCALL callback(void *context, Uint8 *samples, int bytes)
{
  (void)context;
  SDL_memset(samples, 0, bytes);
  SDL_AtomicIncRef(&calls);
}

static int graphics(void)
{
  /* SIMD-disabled Intel builds must process full eight-byte groups too. */
  Uint8 a[9] = { 200 }, b[9] = { 100 }, out[9] = { 0 };
  FPSmanager fps;
  SDL_Surface *surface, *zoom;
  SDL_Renderer *renderer;
  int success;
  a[8] = 40;
  b[8] = 2;
  SDL_initFramerate(&fps);
  if (SDL_getFramerate(&fps) <= 0 || SDL_imageFilterAdd(a, b, out, 9) ||
      out[0] != 255 || out[8] != 42) return 0;
  surface = SDL_CreateRGBSurfaceWithFormat(0, 8, 8, 32, SDL_PIXELFORMAT_RGBA32);
  if (!surface) return 0;
  renderer = SDL_CreateSoftwareRenderer(surface);
  success = renderer && !boxRGBA(renderer, 0, 0, 7, 7, 240, 30, 40, 255);
  if (renderer) {
    SDL_RenderPresent(renderer);
    SDL_DestroyRenderer(renderer);
  }
  zoom = zoomSurface(surface, 2, 2, 0);
  success = success && zoom && zoom->w == 16 && zoom->h == 16 &&
    *(Uint8 *)zoom->pixels == 240;
  SDL_FreeSurface(zoom);
  SDL_FreeSurface(surface);
  return success;
}

int main(int argc, char **argv)
{
  FILE *report = stdout;
  SDL_AudioDeviceID device = 0;
  SDL_AudioSpec want;
  Sint16 silence[4096] = { 0 };
  int tries, status = 1;
#ifdef __IPHONEOS__
  char path[1024];
  SDL_snprintf(path, sizeof(path), "%s/Documents/playback.txt", SDL_getenv("HOME"));
  report = fopen(path, "w");
  if (!report) return 1;
#endif
  (void)argc;
  (void)argv;
#define CHECK(expr) do { if (!(expr)) { \
  fprintf(report, "FAIL: %s: %s\n", #expr, SDL_GetError()); goto done; \
} } while (0)
  CHECK(SDL_Init(SDL_INIT_TIMER | SDL_INIT_AUDIO) == 0);
  CHECK(SDL_strcmp(SDL_GetCurrentAudioDriver(), "coreaudio") == 0);
  CHECK(graphics());
  fprintf(report, "gfx OK, driver=coreaudio\n");
  fflush(report);
  SDL_zero(want);
  want.freq = 44100;
  want.channels = 1;
  want.format = AUDIO_S16SYS;
  want.samples = 1024;
  device = SDL_OpenAudioDevice(NULL, 0, &want, NULL, 0);
  CHECK(device);
  CHECK(!SDL_QueueAudio(device, silence, sizeof(silence)));
  CHECK(SDL_GetQueuedAudioSize(device) == sizeof(silence));
  SDL_PauseAudioDevice(device, 0);
  for (tries = 0; tries < 250 && SDL_GetQueuedAudioSize(device); ++tries)
    SDL_Delay(20);
  CHECK(!SDL_GetQueuedAudioSize(device));
  SDL_CloseAudioDevice(device);
  fprintf(report, "queue drained\n");
  fflush(report);
  want.channels = 2;
  want.callback = callback;
  device = SDL_OpenAudioDevice(NULL, 0, &want, NULL, 0);
  CHECK(device);
  SDL_PauseAudioDevice(device, 0);
  for (tries = 0; tries < 250 && SDL_AtomicGet(&calls) < 3; ++tries)
    SDL_Delay(20);
  CHECK(SDL_AtomicGet(&calls) >= 3);
  SDL_PauseAudioDevice(device, 1);
  status = 0;
done:
  if (device) SDL_CloseAudioDevice(device);
  SDL_Quit();
  if (!status) fprintf(report, "PASS: %d callbacks, closed\n", SDL_AtomicGet(&calls));
  if (report != stdout) fclose(report);
  return status;
}
