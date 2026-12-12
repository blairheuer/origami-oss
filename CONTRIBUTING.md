# Contributing to Origami Studio

We want to make contributing to this project as easy and transparent as
possible. Bug reports, feature requests and pull requests are all welcome.

## Getting started

1. Fork the repository and create a branch from `main`.
2. Build it: `./build.sh --build` (see [README.md](README.md#building-from-source)).
3. Open the project with `./build.sh --open` and make your change.

## Pull requests

1. Keep each pull request small and focused on one change.
2. If you add code that should be tested, add tests. Run them with
   `./build.sh --test` and make sure they pass.
3. If you add, remove or rename source files or libraries, update
   `scripts/targets.json` and re-run `./build.sh` (see `scripts/README.md`).
4. If you change a FlatBuffers schema (`xplat/diamond/**/schemas/*.fbs`),
   regenerate the generated headers instead of editing them by hand.
5. Describe what the change does and how you tested it. For UI changes, include
   a screenshot or a short screen recording.
6. If you haven't already, complete the Contributor License Agreement ("CLA").

## Contributor License Agreement ("CLA")

In order to accept your pull request, we need you to submit a CLA. You only
need to do this once to work on any of Meta's open source projects.

Complete your CLA here: <https://code.facebook.com/cla>

## Issues

We use GitHub issues to track public bugs and feature requests. Please make
sure your description is clear and includes:

- your macOS and Xcode versions,
- the steps to reproduce, and
- when possible, a minimal `.origami` document that shows the problem.

Meta has a [bounty program](https://www.facebook.com/whitehat/) for the safe
disclosure of security bugs. In those cases, please go through the process
outlined on that page and do not file a public issue.

## Coding style

Objective-C, Objective-C++ and C++ code follows the conventions of the
surrounding code:

- `NS_ASSUME_NONNULL_BEGIN`/`END` in headers and implementation files.
- Designated initializers are marked; unsupported initializers are disabled.
- Immutable models; no output parameters.
- `std::min`/`std::max` instead of `MIN`/`MAX`; no C-style casts.
- No disabled compiler warnings.
- Smart pointers instead of `new`/`delete` in C++.

Class prefixes follow the project's code name, "Diamond": `DE` (Editor),
`DR` (Renderer), `DM` (common), `DV` (Viewer). C++ code lives in the
`facebook::diamond` namespace.

## Code of Conduct

This project has adopted a Code of Conduct that we expect project participants
to adhere to. Please read [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).

## License

By contributing to Origami Studio, you agree that your contributions will be
licensed under the [LICENSE](LICENSE) file in the root directory of this source
tree (Apache License, Version 2.0).
