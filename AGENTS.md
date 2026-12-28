# Inkfall project guidance

Target Godot 4.8 stable. Check new engine features against the 4.8 docs
and prefer them where they fit the task. Reuse query and result objects for
repeated physics checks, as in the maze's standing clearance test. Verify
rendering changes with the actual renderer as well as headless startup.

The entire game uses LIMBO-like cinematic monochrome black silhouettes. This
applies to every chapter, region, test entrance, and future scene, not only
chapter one. Keep foreground/playable masses heavy and near-black, with
uneven luminous air, layered distant forms, and restrained detail. Do not
reintroduce grey material illustration or a different regional art style.
This is an established user direction; do not ask the user to restate it.

For level/environment art, lighting, scene depth, character light integration,
or camera composition, read and use
[inkfall-cinematic-level-art](.cursor/skills/inkfall-cinematic-level-art/SKILL.md).
Its linked standards and timestamped LIMBO study hold the project's visual direction.
Before new environment work, scene rebuilds or asset creation, also read the
[formal chapter-one study](docs/art/chapter-01-study/README.md), especially
[production rules](docs/art/chapter-01-study/RULES.md) and the
[reuse catalogue](docs/art/chapter-01-study/REUSE.md). Check existing independent
assets and mature interaction components before creating replacements. The study
distinguishes active formal content from retained and unaccepted resources.
Apply character guidance for the current chapter; archived prototype designs do
not authorize replacing the current player or animation assets.

Runtime screenshots, reference-video extracts, and local rollback copies belong
under ignored `artifacts/`, outside game resources. Preserve existing uncommitted
changes when making a rollback point. User instructions take precedence over
project guidance.

When a concept image exists, match the actual playable view closely,
especially the lighting. Preserve the original reference and compare it
with native gameplay captures from the same camera position. Check framing,
silhouette mass, light direction, fog depth, bloom, shadows and reflections
in the still and during movement. Correct the scene when it diverges.
