# NOTICE

## ZombieBuddy (upstream)

- Author: Andrey "Zed" Zaikin
- Source: https://github.com/zed-0xff/ZombieBuddy (MIT, Steam Workshop 3619862853)
- This project references upstream string constants, class/method names and
  load/preload semantics in order to localize them. Upstream license text is
  included in `LICENSE`. ZombieBuddyCN is an independent localization and is
  not affiliated with or endorsed by the upstream author.

## ASM (embedded, relocated)

- ASM is embedded inside ByteBuddy (net.bytebuddy.jar.asm), which is bundled in
  ZombieBuddy.jar. This project extracts that ASM and relocates it to the
  private namespace `zbcn.asm` for the transformer. ASM license: BSD-3-Clause /
  Apache 2.0 (see https://asm.ow2.io/).

## Noto Sans SC (bundled subset)

- Font: Noto Sans SC (SIL Open Font License 1.1), source:
  https://github.com/google/fonts (ofl/notosanssc). The bundled file is a
  weight-400, subset TTF generated at build time with fonttools.

## Project Zomboid

- Project Zomboid and its modding APIs are copyright The Indie Stone. This mod
  does not contain game assets and is not affiliated with The Indie Stone.
