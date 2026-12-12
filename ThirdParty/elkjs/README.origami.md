# elkjs 0.13.0 development snapshot (third-party)

`elkjs-0.13.0/` contains the 12 files produced by the upstream npm packaging
command after building pinned, unmodified elkjs and ELK sources. This is a
locally built development snapshot, not a published npm release. The Origami
build only copies these resources; Java, Node.js, and Gradle are build tools
and are not bundled with Origami.

## Provenance

- elkjs source: https://github.com/kieler/elkjs/tree/720f63d90b97361f93030573e2370097b68be1e8
- ELK core source: https://github.com/eclipse/elk/tree/b715fb10e90f3691fee1bd77a6c680247e8b2b0e
- ELK core manifest version: `0.13.0.qualifier`
- Upstream license metadata: `EPL-2.0 OR GPL-3.0-or-later`
- Origami's selected license: EPL-2.0; original license files and copyright headers are retained.

Source archive SHA-256:

- elkjs: `f32503bc10f5caf11cac356e491d27b40039a2a0c82da4dc37da55f8b0d32713`
- ELK core: `29c75a0ecacdce8947a65389df508106062f2465fd047cc67d010f2a7e7111c7`

Generated `elkjs-0.13.0.tgz` SHA-256:
`867caec2c96f56a1804eee2c989ca9e3b692888d5002238aa9be95be369e7a5b`

Generated runtime SHA-256:

- `lib/elk.bundled.js`: `9a723a16c24d9dae9b90a6202a7c70de029bc134d6268932edb26df7b6936a77`
- `lib/elk-worker.js`: `005266c37187bada8c591832eeb825c39a01183be2f58313229a267efc09bb81`
- `lib/elk-worker.min.js`: `3216ccd7942c5bddfd19c3c7f89141d74e28782ef92bfc24e0286608f1f19623`

## Build

Build tools: Temurin Java `17.0.21+9`, Node.js `24.22.1`, npm `11.19.1`,
Gradle `8.10`, on macOS ARM64. The two source checkouts are siblings named
`elkjs/` and `elk/`, as upstream requires.

```sh
cd elkjs
npm ci
gradle lib --no-daemon --max-workers=2
npm run js
npm test
npm pack --ignore-scripts
```

Gradle's `org.eclipse.elk.core.meta:0.13.0-SNAPSHOT` build dependency resolved
to a JAR with SHA-256
`b34e14211ea56f9466584f5faff4c973226df27c625a950f15fe87020569ffe3`.
Archive hashes, this build-input hash, and generated-output hashes distinguish
this snapshot from a future rebuild using changed snapshot dependencies.

The original elkjs source files remained byte-identical to the pinned source
archive after building; the 43 upstream tests passed. The vendored package
files were compared byte-for-byte with the generated package archive.

## Resources and notices

The build copies the entire versioned directory into the macOS app and test
bundle resources. JavaScriptCore loads `elkjs-0.13.0/lib/elk.bundled.js`.

`LICENSE.md` beside this README is an unchanged copy of elkjs's original
license. `elkjs-0.13.0/elk-source-notices/` preserves the ELK core source
project's `LICENSE.md`, `NOTICE.md`, and `DEPENDENCIES`. Those notices describe
the wider ELK project, not just the algorithms included in this JavaScript build.
The offline app notice lives in `Editor/App/en.lproj/Licenses.rtf`.

For updates, pin both source revisions, preserve upstream sources/notices,
record the resolved build inputs and output hashes, and update the bundled
resource paths and offline notices together.
