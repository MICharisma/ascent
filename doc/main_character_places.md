# MainCharacter place codes

MainCharacter, MICharisma's naming service, defines the shared codes for countries, states, counties and towns. `bin/rails main_character:sync_places` adopts them in Ascent: each matched record's `entity_code` becomes its MainCharacter code (such as `MIC-MAIN-SUBDIV-US-IN-ADAMS`), and its Ascent code (`COUNTY-USA-IN-ADAMS`) stays bound in `EntityCode` as an alias. Seed files and links that use the Ascent code keep resolving, and `Seeds::LibraryImporter` keeps an adopted code when it replays them, without binding the MainCharacter code in Ascent's own catalog.

Seeding never calls MainCharacter; run the sync as its own step. It needs the `main_character-client` gem from the MainCharacter repository (`clients/main_character-client`), `MAIN_CHARACTER_ENDPOINT` and `MAIN_CHARACTER_API_TOKEN`.

Every match is by identifier, never by name:

| Ascent record | Matched by | MainCharacter tier |
| --- | --- | --- |
| Country | ISO 3166-1 code; Ascent's `UK` is ISO `GB` | `CTRY` |
| State | ISO 3166-2 code from country and state (`US-IN`, `CA-ON`) | `DIV` |
| County | FIPS code | `SUBDIV` |
| Municipality | Census place GEOID on its jurisdiction, for incorporated places (class G4110) only | `LOC` |

A municipality's GEOID comes from the TIGER boundary import (`gis:import_tiger` on the PLACE layer), so import boundaries first. Townships, wards and other municipalities without an incorporated-place GEOID keep their Ascent codes, as do districts.

MainCharacter holds a county and a city on the same land as one place, with the lower tier as an alias. Richmond city, Virginia, the county equivalent, takes `MIC-MAIN-SUBDIV-US-VA-RICHMOND_CITY`, and the municipality takes `MIC-MAIN-LOC-US-VA-RICHMOND`; both name one MainCharacter place. The task lists places MainCharacter does not know, and MainCharacter codes another Ascent record already holds, and leaves them unchanged. A second run changes nothing.
