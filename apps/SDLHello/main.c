/* Click, tap or press Space for a wink and a short chirp. */
#include <SDL2/SDL.h>
#include <SDL2/SDL2_gfxPrimitives.h>

static SDL_AudioDeviceID openSpeaker(void)
{
  SDL_AudioSpec want;
  SDL_zero(want);
  want.freq = 44100;
  want.format = AUDIO_S16SYS;
  want.channels = 1;
  want.samples = 1024;
  if (SDL_InitSubSystem(SDL_INIT_AUDIO) < 0) return 0;
  return SDL_OpenAudioDevice(NULL, 0, &want, NULL, 0);
}

static void chirp(SDL_AudioDeviceID speaker)
{
  Sint16 sound[4410];
  int i;
  for (i = 0; i < 4410; ++i) {
    double t = i / 4410.0;
    sound[i] = (Sint16)(6000 * (1 - t) * SDL_sin(6.2831853 * t * (80 - 30 * t)));
  }
  SDL_ClearQueuedAudio(speaker);
  if (SDL_QueueAudio(speaker, sound, sizeof(sound)) < 0)
    SDL_Log("Cannot queue chirp: %s", SDL_GetError());
  SDL_PauseAudioDevice(speaker, 0);
}

static void box(SDL_Renderer *r, int x, int y, int w, int h)
{
  SDL_Rect rect = { x, y, w, h };
  SDL_RenderFillRect(r, &rect);
}

static void draw(SDL_Renderer *r, int wink)
{
  SDL_SetRenderDrawColor(r, 23, 30, 53, 255);
  SDL_RenderClear(r);
  SDL_SetRenderDrawColor(r, 255, 243, 204, 255);
  box(r, 10, 8, 20, 22);
  box(r, 11, 7, 18, 24);
  box(r, 12, 32, 16, 1);
  if (wink) SDL_SetRenderDrawColor(r, 255, 147, 85, 255);
  else SDL_SetRenderDrawColor(r, 83, 221, 207, 255);
  box(r, 12, 10, 16, 13);
  box(r, 12, 27, 2, 1);
  SDL_SetRenderDrawColor(r, 23, 30, 53, 255);
  box(r, 21, 27, 6, 1);
  box(r, 16, 13, 1, 3);
  if (wink) box(r, 22, 14, 3, 1);
  else box(r, 23, 13, 1, 3);
  box(r, 17, 18, 1, 1);
  box(r, 18, 19, 4, 1);
  box(r, 22, 18, 1, 1);
  if (wink) {
    arcRGBA(r, 29, 16, 4, 315, 45, 255, 147, 85, 255);
    arcRGBA(r, 29, 16, 7, 315, 45, 255, 147, 85, 255);
  }
  SDL_RenderPresent(r);
}

int main(int argc, char **argv)
{
  SDL_Window *window = NULL;
  SDL_Renderer *renderer = NULL;
  SDL_AudioDeviceID speaker = 0;
  SDL_Event event;
  int wink = 0, status = 1;
  Uint32 flags = SDL_WINDOW_ALLOW_HIGHDPI;
#ifdef __IPHONEOS__
  flags |= SDL_WINDOW_BORDERLESS;
#endif
  (void)argc;
  (void)argv;
  if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_TIMER) < 0) goto done;
  window = SDL_CreateWindow("SDL Hello", SDL_WINDOWPOS_CENTERED,
    SDL_WINDOWPOS_CENTERED, 400, 400, flags);
  if (!window) goto done;
  renderer = SDL_CreateRenderer(window, -1, 0);
  if (!renderer || SDL_RenderSetLogicalSize(renderer, 40, 40) < 0) goto done;
  draw(renderer, wink);
  speaker = openSpeaker();
  if (!speaker) SDL_Log("No speaker: %s", SDL_GetError());
  while (SDL_WaitEvent(&event)) {
    if (event.type == SDL_QUIT || (event.type == SDL_KEYDOWN &&
        event.key.keysym.sym == SDLK_ESCAPE)) {
      status = 0;
      break;
    }
    /* SDL sends a mouse press for the first touch by default. */
    if (event.type == SDL_MOUSEBUTTONDOWN || (event.type == SDL_KEYDOWN &&
        event.key.keysym.sym == SDLK_SPACE && !event.key.repeat)) {
      wink = !wink;
      if (speaker) chirp(speaker);
    } else if (event.type != SDL_WINDOWEVENT &&
               event.type != SDL_APP_DIDENTERFOREGROUND) {
      continue;
    }
    draw(renderer, wink);
  }
done:
  if (status) SDL_Log("SDL Hello: %s", SDL_GetError());
  if (speaker) SDL_CloseAudioDevice(speaker);
  if (renderer) SDL_DestroyRenderer(renderer);
  if (window) SDL_DestroyWindow(window);
  SDL_Quit();
  return status;
}
