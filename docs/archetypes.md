# Archetypes

An archetype is a folder under `archetypes/`. The factory discovers it automatically; no HCL change is needed to add one.

```
archetypes/
├── _shared/
│   ├── common/            merged into every repository
│   └── infrastructure/    merged as infrastructure/ when the manifest sets "infrastructure": true
└── <name>/
    ├── archetype.json
    └── scaffold/          seeded once into new repositories
```

Files ending in `.tftpl` are rendered with `templatefile()` and the suffix is dropped. Other files are copied as they are. Files in `<name>/scaffold/` win over shared files with the same path.

## Manifest

```json
{
  "description": "Spring Boot service packaged as a container and deployed to ECS Fargate",
  "default_branching": "trunk",
  "infrastructure": true,
  "ecr": true,
  "build": {
    "workflow": "build-java",
    "inputs": { "java_version": "21", "build_tool": "gradle", "gradle_tasks": "build", "artifact_type": "image" }
  },
  "deploy": {
    "workflow": "deploy-ecs",
    "inputs": { "container_name": "app" }
  },
  "publish": null
}
```

| Field | Meaning |
| --- | --- |
| `default_branching` | `trunk` (release on every merge) or `tag-release` (release on `v*` tags) |
| `infrastructure` | Adds `infrastructure/`, an OpenTofu plan per environment on pull requests and an apply per environment before deploying |
| `ecr` | Creates an ECR repository per environment and grants the application role push access |
| `build` | Library workflow and default inputs for the build job; `null` for no build |
| `deploy` | Library workflow run once per environment after the build and the infrastructure |
| `publish` | Library workflow run once after the build, for packages that are not deployed to environments |

The keys of `build.inputs`, `deploy.inputs` and `publish.inputs` are the only keys a repository can override through `with`. The contract checks reject any other key.

## Adding an archetype

1. Create `archetypes/<name>/archetype.json`, reusing existing library workflows when possible.
2. Add the starter files under `archetypes/<name>/scaffold/`. Keep them minimal, buildable and tested so the first release run is green.
3. If a new build or deploy step is needed, add it to `templates/library/` as a reusable workflow with `workflow_call` inputs of type `string`.
4. Add the archetype to `examples/projects/sample/terraform.tfvars` and to the repository list in `project/tests/sample.tftest.hcl`.
5. Open a pull request. The platform plan adds the new value to the `archetype` custom property.

## Changing an archetype

Scaffold changes only affect repositories created afterwards. Manifest changes regenerate the managed workflows of every repository that uses the archetype on the next apply, so treat them like a library release.
