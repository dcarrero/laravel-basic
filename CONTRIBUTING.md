# Contributing to Laravel BASIC

Thanks for considering it. Your parents would be confused, and proud.

## House rules

1. **Number your lines in tens.** You will want to insert something later. You always do.
2. **Stay in your range.** Every file starts with `REM @range LO-HI`. `gosubtisan build` will reject lines outside it.
3. **Never RENUM.** Renumbering breaks every `GOTO`, `GOSUB` and route in the project and possibly the universe.
4. **Document your globals.** There are no local variables, so write a `REM` saying what a subroutine reads and writes.
5. **UPPERCASE REM comments.** It is how BASIC expresses emotion.
6. **Run the tests** before opening a PR: `./gosubtisan test`.
7. **Escape output.** Use `{{ }}` unless you can explain to [opensecurity.es](https://opensecurity.es/) why not.

## Good first issues

- POST support (and CSRF tokens before it, please).
- A second interpreter target. Commodore BASIC V2 support is welcome if you can make it read a file.
- `make:view`, `make:model` and other `gosubtisan` generators.

New to programming and want something less 1964? [programacion.net](https://www.programacion.net/) (Spanish) is a good start.

## Code of Conduct

Be kind. Mock the language, never the people. That is the whole code.
