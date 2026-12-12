# Origami agent documentation

This folder keeps documentation for people and agents. Each
`patches/<prototype>.md` is the complete patch document produced by
`origami-document-patches`: prose, ports, examples, code analogies, Sample and
Schema. The finished Markdown is the source for downstream documentation
formats; the app harvest and C++ source are its evidence.

## Migration

The Transition file is the Markdown pilot. The remaining patches follow in
reviewable batches. Components, concepts and guides will have their own folders.

`patches.json` and `components.json` remain on their existing pipeline during
this migration. The app currently bundles those JSON files, not the new
Markdown folder. A final change will generate the JSON from Markdown and bundle
the folder. This pilot changes neither JSON nor build targets.

## Read by task

| Task | Sections |
| --- | --- |
| Find a patch | Keywords and Short Description |
| Choose between patches | Short Description and Pseudocode |
| Build with it | Description, Ports and Port Notes |
| Troubleshoot or explore edge cases | How It Works and Notes |
| Translate behavior into code | JavaScript and Swift |
| Inspect the serialized instance | Sample and Schema |

Runtime patch definitions remain authoritative for the live port shape. These
files document the definitions and behavior of the source revision they were
generated from.

## Generate

The patch documents are generated from the app's patch definitions and C++
source by a documentation pipeline that is not part of this repository. Do not
hand-edit generated patch documents; copy only finished Markdown into this
folder.
