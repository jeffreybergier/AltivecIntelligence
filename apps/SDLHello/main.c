/* Click, tap or press Space to wink. No assets, fonts or other libraries. */
#include <SDL2/SDL.h>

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
  SDL_RenderPresent(r);
}

int main(int argc, char **argv)
{
  SDL_Window *window = NULL;
  SDL_Renderer *renderer = NULL;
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
    } else if (event.type != SDL_WINDOWEVENT &&
               event.type != SDL_APP_DIDENTERFOREGROUND) {
      continue;
    }
    draw(renderer, wink);
  }
done:
  if (status) SDL_Log("SDL Hello: %s", SDL_GetError());
  if (renderer) SDL_DestroyRenderer(renderer);
  if (window) SDL_DestroyWindow(window);
  SDL_Quit();
  return status;
}
