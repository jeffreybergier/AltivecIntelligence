# Altivec Intelligence FAQ

## AI Questions

### Do I have to use AI?
No. The `altivec` service runs build commands. Version 3 no longer bundles
coding assistants. See the [migration guide](container-v3.md) for changes
from the previous image.

### I have moral and/or ethical objections to using LLM technology
Then please don't use it. See the quick start guide for commands on how to use it 
without AI.

### Why use AI for retro development?
While modern Objective-C and Swift provide "syntactic sugar" (like ARC and
Properties) that makes development easier for humans, AI is perfectly capable of
handling the verbosity of manual `[retain]` and `[release]` calls. This allows
developers to focus on features while the AI manages the boilerplate of older
runtimes.

### If I have no software development experience can I make apps?
I really think having a software development background helps with guiding the AI.
That said, I want you to try. Even if the code is not good, if the app works
for you, then it works for you and you should feel extremely accomplished.

### Can I use my own assistant?
Yes. Run it on the host, point it at the project instructions, and ask it to
run builds with `docker compose run --rm altivec "make"`.

## Safety Questions

### Which files can a build access?
The default Compose configuration gives the build write access to the project
and the dedicated `~/.altivec` home. Review mounts and build scripts before
running them. Docker does not restrict a host-side assistant's permissions.

### What about SSH access?
The container's home directory is the `~/.altivec` folder on your host (mounted
as `/root` via `compose.yml`). SSH access is therefore **disabled by default**:
the container has no keys unless you provide them. To enable it — for example to
use the [manual deployment recipes](deployment.md) with real hardware — place
your keys in
`~/.altivec/.ssh/` on the host, where they appear as `/root/.ssh` inside the
container. Any process in the container can use those keys. Only expose them
to trusted builds.

## Objective-C Questions

### My Project is Full of Errors and Warnings!
When targeting these old platforms you have a basic lowest common denominator 
problem. Meaning you can only use APIs that were available in the lowest system
you want to target. When Altivec builds the different slices of the Mac app, it
outputs the warnings from that compiler.

In general, deprecation warnings from newer SDKs is OK. These deprecated 
functions work fine. But if you see warnings about "'Foo' may not respond to 
selector 'Bar'" then you will likely experience a crash when you run on an old
system. So please remove those.

You can ask the AI

```
Can you rebuild the app and summarize all the warnings for me? You can ignore
deprecation warnings for now.
```

### Where can I learn about programming legacy Objective-C?
I recommend the following resources:
- [RyPress Objective-C](http://web.archive.org/web/20160317182651/http://rypress.com/tutorials/objective-c/index)
- [Lapcat Software Blog](https://lapcatsoftware.com/articles/): A series of blog posts about how to make Mac apps without a NIB (Part [1](https://lapcatsoftware.com/blog/2007/05/16/working-without-a-nib-part-1/), [2](https://lapcatsoftware.com/blog/2007/06/04/working-without-a-nib-part-2-also-also-wik/), [3](https://lapcatsoftware.com/blog/2007/06/10/working-without-a-nib-part-5-no-3/), [4](https://lapcatsoftware.com/blog/2007/06/17/working-without-a-nib-part-4-setapplemenu/), [5](https://lapcatsoftware.com/blog/2007/07/10/working-without-a-nib-part-5-open-recent-menu/), [6](https://lapcatsoftware.com/blog/2007/11/25/working-without-a-nib-part-6-working-without-a-xib/), [7](https://lapcatsoftware.com/blog/2008/10/20/working-without-a-nib-part-7-the-empire-strikes-back/), [8](https://lapcatsoftware.com/articles/working-without-a-nib-part-8-the-nib-awakens.html), [9](https://lapcatsoftware.com/articles/working-without-a-nib-part-9-shipping.html), [10](https://lapcatsoftware.com/articles/working-without-a-nib-part-10.html), [11](https://lapcatsoftware.com/articles/working-without-a-nib-part-11.html), [12](https://lapcatsoftware.com/articles/working-without-a-nib-part-12.html))

### What architectures and SDKs are supported?

See the table below to understand the compilers and SDKs used:

| Target | Compiler | SDK | Architectures | Compatibility |
| :--- | :--- | :--- | :--- | :--- |
| **Mac (Legacy)** | Apple GCC 4.2.1 | 10.5 | ppc, x86 | 10.4 Tiger+ |
| **Mac (Modern)** | OSXCross Clang 21 wrappers | 11.3 | x64, arm64 | 10.9 Mavericks+ |
| **iPhone** | Ubuntu Clang 21 + current cctools | 8.4 | armv7, arm64 | iPhone 3GS+ iOS 5.0+ |

Even though the Mac version uses 2 compilers and 2 SDKs, it combines them into
one Universal Binary with the lipo command.

## How do I run static analysis on my code?
For modern targets (X64, ARM64, and iPhone), you can use the Clang Static Analyzer. Run the following command in your app's directory:
```bash
make analyze
```
This will check for common issues like memory leaks, null pointer dereferences, and other logic errors using the modern Clang 21 toolchain.

## Project Origins

### Why was this project built?
About a year ago, I was hard at work on [MathEdit for
OpenStep](https://github.com/jeffreybergier/MathEdit). This project was very fun
but it was extremely tedious. I wrote all of the old Objective-C by hand, and I
maintained a fleet of virtual machines to enable building the project in the
native development environment for that period. Updating the app required
booting up 5 different VMs and compiling one by one to build binaries. It was
extremely time-intensive and tedious.

To avoid this, I wanted a portable cross-compile environment that uses the most
compatible SDKs so that I only need to build it once and run it everywhere. This
project provides that fast, containerized environment, allowing you to build for
everything from Tiger PPC to modern Apple Silicon in one place.
