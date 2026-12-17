# Deploy Ascent staging with MainCharacter

Use the Ascent Railway project's `staging` environment and `begin.ascent.ing`.
Railway is configured to build the `build` branch from `MICharisma/ascent` with
the repository Dockerfile. An explicit upload can deploy a different reviewed
revision; check the deployment before continuing. The Dockerfile fetches the seed
catalog and shared importer at its recorded submodule commits.

Keep the existing primary, cache, queue, and cable database URLs and upload
volume. Rails runs with `RAILS_ENV=staging`; the public domain routes to port 80,
and `/up` is the health check.

Store these settings in Doppler `ascent/stg` and copy them to the web service:

| Variable | Value |
|---|---|
| `BUNDLE_GITHUB__COM` | `x-access-token:<read-only MainCharacter repository token>` |
| `MAIN_CHARACTER_ENDPOINT` | `https://character.mikeymicrophone.fun` |
| `MAIN_CHARACTER_SCOPE` | `ascent.staging` |
| `MAIN_CHARACTER_API_TOKEN` | A separate Ascent staging client credential |
| `TYPESAFE_API_KEY` | The configured key for Jev name readings |
| `SKIP_SEEDS` | `1` during deployment |

Provision that client in MainCharacter using `main_character:provision_client`, with
`MAIN_CHARACTER_SOURCE_KEY=ascent:people`, `MAIN_CHARACTER_CLIENT_NAME=Ascent staging`, and
`MAIN_CHARACTER_PUBLIC_FIGURES=1`. Run `main_character:embed_origins` for the same scope with
`EMBED_ORIGINS=https://begin.ascent.ing`. Keep the identity-authority credential
separate from the consumer credential.

## Migrate existing staging data

Back up the primary database and rehearse the [Citizen compatibility
migrations](https://linear.app/ascent-approval/document/ascent-elections-jurisdictions-and-identity-reconciliation-420c2f195fb6) against the backup.
Before the MainCharacter rename, compare Ascent sync entity and review IDs with MainCharacter, and compare person and candidacy bindings with current Ascent IDs. If earlier UUID migrations left stale IDs, back up both databases and reconcile the bindings and sync records before running imports. Check `citizen_merges` and `candidacy_merges` when old records were consolidated, and preserve their history. Clear a stale name-feed cursor so the renamed client can establish a current cursor.

Stop the old web deployment before applying the upgrade. Its writers use the
old table and column names. The new deployment's `./bin/rails db:prepare`
pre-deploy command applies the schema and data migrations.
`SKIP_SEEDS=1` prevents automatic reference imports during database preparation.
Run `SKIP_SEEDS=0 bin/rails db:seed` explicitly when a reference catalog update
is intended.

Require the exact deployment to reach `SUCCESS`, then check `/up`, a Citizen
profile, a candidacy, and the mountain pages. Verify that legacy `PERSON-` codes
resolve to the same Citizen IDs, and that existing channel owners, Voter
accounts, and ratings remain intact.

Run `bin/rails main_character:sync_citizens` to import real citizens and cache their names.
Inspect the reported states: failed imports require repair; held names need a
current reading through `main_character:read_overflow` and, when uncertain,
`main_character:review_names`. Rerun synchronization after settling those readings. Identity reviews
and possible local duplicates require decisions before those records can finish
adopting MainCharacter codes. Verify a synced Citizen's page and code alias after import.
The recurring jobs poll name changes every five minutes and revalidate names
at 4am each day.
