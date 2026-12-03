# axe-core

The accessibility testing engine that `spec/features/accessibility_spec.rb`
runs in the browser (see `spec/support/axe.rb`). Vendored so the specs need
neither Node.js packages nor network access.

| | |
|---|---|
| Version | 4.14.1 |
| Source | https://registry.npmjs.org/axe-core/-/axe-core-4.14.1.tgz |
| Archive SHA-1 (npm `shasum`) | `14d8a6f3f085afd126b8b5ca1e42e50e17fb1d99` |
| Archive SHA-512 (npm `integrity`) | `sha512-FHfa+lmNjQZfJz1q8wKqIDwC6DExcHt/pkjNQb09a3NPjCKg2rhu5qb2S4r76ASyFNNtuFooJpZe37OgudVGtQ==` |
| `axe.min.js` SHA-256 | `29348999450cdf2849a8e70b7912fc2da85a849da39c0d0d5394f51d4a9ed95c` |
| Licence | MPL-2.0 (`LICENSE`); bundled third-party code: `LICENSE-3RD-PARTY.txt` |

`axe.min.js`, `LICENSE` and `LICENSE-3RD-PARTY.txt` are copied unmodified from
the `package/` directory of the archive.

## Updating

1. Download the new archive from the npm registry and check it against the
   `dist.shasum` and `dist.integrity` values the registry reports for it.
2. Replace the three files above with the ones in the archive.
3. Update the version and the checksums in this file.
4. Run `rspec --tag accessibility`: a new version can bring new rules.
