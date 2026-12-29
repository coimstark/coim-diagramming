# Releasing and maintenance

## Release the SDK

`coim_diagram_core` and `coim_diagram_flutter` are released together, core first. Both belong to
the verified publisher `coim.uk`. No other package is published.

1. Set the same `version` in both pubspecs, update the `coim_diagram_core` constraint for a new
   minor version, and update the changelogs.
2. Check the archives in clean apps outside the repository:

   ```sh
   python3 tools/release/verify_consumer.py
   ```

3. Commit, wait for CI, and tag the core:

   ```sh
   git tag coim_diagram_core-v0.2.1 && git push origin coim_diagram_core-v0.2.1
   ```

4. When pub.dev lists that version, tag `coim_diagram_flutter-v0.2.1` the same way.
5. Check the public packages:

   ```sh
   python3 tools/release/verify_consumer.py --from-pub 0.2.1
   ```

6. Update the website version in `website/src/site_data.mjs` and regenerate the API catalog:

   ```sh
   python3 tools/docs/generate_api_docs.py && node website/build.mjs
   ```

The `Publish` workflow uploads through GitHub's OIDC identity. This needs automated publishing
enabled for each package on its pub.dev admin page, with the tag pattern
`<package>-v{{version}}`. A published version can never be changed.

## Release the server

Change its version and changelog and build the image. It is never published to pub.dev.

## Continuous integration

`.github/workflows/ci.yml` runs on changes to packages. `tools/ci/select_tests.py` limits tests to
one domain when only that domain changed. Native builds, the bpmn.io comparisons, and release
checks run on demand from the Actions tab.

## Follow bpmn.io

[`upstream/manifest.json`](../upstream/manifest.json) pins the 28 upstream projects.

1. `node tools/upstream/sync.mjs --checkout && node tools/upstream/audit.mjs`
2. `dart run tools/codegen/bin/generate_moddle.dart`, then `verify_codegen.dart`
3. Run the seven comparisons listed in [CONTRIBUTING.md](../CONTRIBUTING.md).
4. `node tools/upstream/rebuild_matrix.mjs`
