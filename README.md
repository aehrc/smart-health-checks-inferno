# Smart Health Checks Inferno

A testing suite for validating FHIR servers against the [Smart Health Checks Implementation Guide](https://build.fhir.org/ig/aehrc/smart-forms-ig/index.html). This project is built on the [Inferno](https://inferno.healthit.gov/) testing framework and provides automated tests to ensure compliance with the Smart Health Checks IG.

## Overview

Smart Health Checks Inferno is designed to validate FHIR servers that implement the Smart Health Checks Implementation Guide. It tests various FHIR resources including:

- Patient
- Practitioner
- Encounter
- Observations (e.g., Blood Pressure, Body Height, Body Weight, Heart Rate, Heart Rhythm, Head Circumference, Waist Circumference, Pathology Result, Smoking Status)
- Questionnaire Responses
- Conditions
- Immunizations
- Medication Statements
- Allergy Intolerances

The test suite validates resource conformance, search capabilities, and reference resolution according to the implementation guide specifications.

## Test suites

The kit has three suites, which run in the same server. Pick one from the list when you start a session.

| Suite | ID | What it holds |
|---|---|---|
| `Smart Health Checks v0.4.0` | `smart_health_checks_v040` | The current suite. It has no form item tests. |
| `Smart Health Checks v0.4.0-wip-forms` | `smart_health_checks_v040_wip_forms` | Work in progress: the form item tests and the Form Items Summary, next to the API tests. Its search tests cover SHALL requirements only. |
| `Smart Health Checks v0.4.0-wip-multi-forms` | `smart_health_checks_v040_wip_multi_forms` | Work in progress: the WIP forms suite generated for two forms, to show how a suite looks with [several forms](#add-a-form). The second form, `Example Vitals Check`, is an example form with nine items that read the same data as health check items under their own names. It is not part of the IG, and the linkId links in its tests' descriptions do not open. |

Until the WIP suites are [generated and committed](#generating-test-files), the server lists only the current suite.

## Questionnaire item tests

The WIP suite, `Smart Health Checks v0.4.0-wip-forms`, also checks whether your server's data can fill or show items of the MBS 715 health check form (`http://www.health.gov.au/assessments/mbs/715`), and whether the server can create or update the kinds of resource the form writes back. There are 101 of these tests, one for each form item listed in `lib/smart_health_checks_test_kit/questionnaire_generator/test_names.yml`; the form's other items have no test. A test's title names the form item and the FHIR elements behind it, for example `Can populate value (Quantity) in Weight > Last result value`. The `Can create` and `Can update` titles name a resource instead of elements, for example `Can create Body Weight from Weight > New result`.

Each test sits under the group of the resource it reads, creates or updates. A group with form item tests has two sub-groups: `FHIR API`, which holds the tests that send requests, and `Form items`, which holds the form item tests. Only the parent group has a run button, and it runs both sub-groups. The suite covers one form; `Form items` is split further when it covers several, see [Add a form](#add-a-form).

| Title starts with | Passes when | Skips when |
|---|---|---|
| `Can populate`, `Can use ... to calculate` | The form's FHIRPath expression gives a value for at least one resource, or pair of resources, that the suite already fetched and the form's own query would return. | No fetched resource matches the form's query, or none gives a value. |
| `Can use ... to show` | The form's condition for showing the item is true for a matching resource. | No fetched resource matches the form's query, or the condition is true for none of them. |
| `Can create`, `Can update` | The create or FHIRPath Patch test in the `FHIR API` sub-group passed. | That test skipped or did not run. |

A `Can create` or `Can update` test fails when the create or FHIRPath Patch test it repeats failed or errored. The other form item tests never fail. They also skip when the FHIRPath library cannot evaluate the form's expression, and the message says so.

The message of a passing test shows what the server's data gave:

- A `Can populate` or `Can use ... to calculate` test gives the expression, its result and the resource it came from, such as `Observation/weight-1`. The four tests that combine two resources give the expression and the result only.
- A `Can use ... to show` test gives the condition and the resource it is true for.
- A `Can create` or `Can update` test names the test it repeats.

What to expect when you run them:

- The form item tests send no requests. The `FHIR API` sub-group of Questionnaire Response Tests ends with one optional search by patient + questionnaire + status for each listed form, with that form's canonical URL as `questionnaire`. The health check form uses this search to find the last completed health check.
- The form accepts only recent results for some items, so older data skips their tests: 12 months for CVD risk > Weight, HbA1c and eGFR, 18 months for uACR, 2 years for CVD risk > Systolic blood pressure, and 5 years for the three cholesterol items.
- The Pathology Result group searches only for the LOINC codes in its `clinical-code` setting in `config.basic.json`, `32309-7` (cholesterol ratio) and `14647-2` (Total Cholesterol). No form item test reads a `32309-7` result. The HDL Cholesterol, HbA1c, uACR and eGFR tests read results with other codes, and the cholesterol ratio test needs an HDL Cholesterol result as well as a Total Cholesterol one, so these five tests skip even when your server has the data.
- `BMI > New result` and `CVD risk > Height` need the Patient group's results, and count only a height measured after the patient turned 18. `BMI > Last result value` needs the Body Height group's results. Run the whole suite to check these three: if the earlier group did not run in the same test run, the test skips and names it.
- History of atrial fibrillation, Diabetes, Years since diabetes diagnosis and Sex assigned at birth check only that the elements are present. Their descriptions say so, and a pass names the elements found instead of an expression.
- Four tests are optional because the Patient profile does not mark their elements Must Support: Home address > No fixed address and the three Medicare number items.

### Form Items Summary

The Form Items Summary group shows one checklist of the 101 form items that have a test, by form section, with the number of each item's test. It reads the latest results in your session and sends no requests, so run the other groups first, and run it again to refresh the checklist. It skips when no form item test has run in the session.

| Mark | Meaning |
|---|---|
| ✅ | The item's test passed. |
| ⏭️ | The test skipped, usually because the server has no data for the item. |
| ❌ | The test failed or errored. |
| ⬜ | The test has no result in this session, for example because its group has not run. |

The group itself passes once any form item test has run, so a pass here does not mean that every item on the checklist works.

### Changing the form item tests

The tests are generated. To change them, edit `lib/smart_health_checks_test_kit/questionnaire_generator/` and run `bundle exec rake smart_health_checks:generate`. The file `test_names.yml` there lists the agreed title and group of each tested item, and generation stops with an error when a listed item gets another title or group.

### Add a form

A suite has form item tests only for the Questionnaires whose resource IDs are in its list. The list is `configs.generic.questionnaire_ids` in the suite's config file. A config without that key, such as `config.040-wip-forms.json`, uses `QUESTIONNAIRE_IDS` in `lib/smart_health_checks_test_kit/questionnaire_generator/questionnaire_ids.rb`, which holds one form, `AboriginalTorresStraitIslanderHealthCheck`. Other Questionnaires in the IG package get no tests.

`config.040-wip-multi-forms.json` is an example with two forms. It lists the health check and `ExampleVitalsCheck`, and adds the file that holds the example form, `example-vitals-check-bundle.json`, to `suite.extra_json_paths`.

A form you add must be in the IG package or in a file listed in `suite.extra_json_paths`, already assembled, and have a canonical URL that no other listed form has.

1. Add the form's resource ID to the suite's list. In a config file, list the health check there too, because the key replaces `QUESTIONNAIRE_IDS`. The order of the list is the order of the forms in the suite. Keep the health check in the list, because generation stops without it.
2. Commit or stash your work under the suite's folder in `lib/smart_health_checks_test_kit/generated/`. The next step rewrites that folder, and leaves it partly rewritten if it stops with an error.
3. Run `bundle exec rake smart_health_checks:generate`.
4. If you changed `QUESTIONNAIRE_IDS`, update the specs that expect the health check to be the only form in it, such as `spec/smart_health_checks_test_kit/questionnaire_item_catalogue_spec.rb`.

Generation stops with an error that names the form when its ID is repeated or not in the package, when it must be assembled first, when it shares a canonical URL with another listed form, or when none of its items gives a test. It also stops, and names the item, when an item cannot be turned into a test. To discard a partly rewritten suite, run `git restore lib/smart_health_checks_test_kit/generated` and delete the untracked files that `git status` shows there.

With two or more forms listed, the suite changes like this:

- Every `Form items` group holds one sub-group per form that has a test there, and no tests beside them. A sub-group has the form's title and the id `form_items_<form id>`, with the form ID in snake case.
- Each form has its own tests, even for an item that another form shares. A test's title comes from its own form's item text and does not name the form. The ids of an added form's tests end with `_form_item_<form id>_<label>_test`, and their file names hold the form ID too.
- The Form Items Summary shows the legend once, then one part per form, with the form's title as a heading, its own totals line and its own section tables. There is no combined total.
- **The numbers and full ids of the health check tests change**, because the tests move one level down. With the health check first in the list, `1.1.2.01` becomes `1.1.2.1.01`, and the full id gains the sub-group's segment. Earlier results in a session no longer attach to these tests, and saved references by number or full id go stale. The tests keep their own ids, titles and file names.

Two limits apply to an added form:

- The hand-kept titles in `test_names.yml` and the overrides in `item_overrides.rb` apply to the health check only. An added form's titles are derived from the form, and its tests have no overrides, so an item whose expression `fhirpath-rb` cannot evaluate skips.
- The linkId link in a test's description opens `https://smartforms.csiro.au/api/fhir/Questionnaire/<form ID>` in FHIRPath Lab. This assumes that the form is hosted there under the same ID. Generation does not check it, so open one link to confirm.

## Hosted instance

A hosted instance of this test kit runs at **<https://inferno.smartforms.io>**, alongside the GP CCMP kit, served by the platform in [aehrc/smart-forms-inferno-platform](https://github.com/aehrc/smart-forms-inferno-platform). Test results there persist across deploys and restarts. The older `shc-inferno-test.smartforms.io` address still resolves to the same instance, so existing vendor links keep working.

**Pushing to `main` here does not deploy anything.** The platform consumes this repository as a gem pinned to a git ref, so a change reaches the hosted instance only when that ref is bumped in the platform's `Gemfile`. The EC2 VM that used to poll this repository every three minutes and rebuild itself, which also deleted all test results each time it did, was decommissioned on 2026-08-27.

The rest of this README covers running the kit locally.

## Quick Start

1. Install Docker and Docker Compose.
2. From the project root, run:
   ```bash
   make setup
   make run
   ```
3. Open http://localhost/ in your browser.

## Prerequisites

- [Docker](https://www.docker.com/get-started)
- [Docker Compose v2](https://docs.docker.com/compose/install/)

## Installation

### Using Docker (Recommended)

1. Clone the repository:
   ```bash
   git clone https://github.com/aehrc/smart-health-checks-inferno.git
   cd smart-health-checks-inferno
   ```

2. Set up the project:
   ```bash
   make setup
   ```

   This command will:
   - Pull the necessary Docker images
   - Build the project
   - Run database migrations

## Running the Application

### Using Docker

Start the application:
```bash
make run
```

This will build and start all the necessary services. Once running, you can access the application at [http://localhost](http://localhost).

### Choosing a validator: HAPI or Aidbox

The test suite validates FHIR resources using a validator service. You can run with either the **HAPI (Java) validator** (default) or the **Aidbox validator**.

#### HAPI validator (default)

The default setup uses the [validator-wrapper](https://github.com/markiantorno/validator-wrapper) (HAPI/Java-based FHIR validator). No extra configuration is needed.

```bash
make setup
make run
```

This uses `compose.yaml`. 

#### Aidbox validator

To run with the [Aidbox validator](https://github.com/beda-software/aidbox-validator) (Aidbox FHIR server + validator worker), set `MODE=aidbox` and ensure you have a valid [Aidbox license](https://aidbox.app).

1. Create a `.env` file in the project root with your Aidbox license:
   ```bash
   AIDBOX_LICENSE=<you-license-key>
   ```

2. Run with Aidbox mode:
   ```bash
   MODE=aidbox make setup
   MODE=aidbox make run
   ```

This layers `compose.aidbox.yaml` on top of `compose.yaml` (`docker compose -f compose.yaml -f compose.aidbox.yaml`). The override replaces `validator-api` with Aidbox and adds the validator worker, so it starts the Aidbox FHIR server and the aidbox-validator worker. The validator is proxied at the same path (`/hl7validatorapi`), so the Inferno app works the same from the user’s perspective.

**Note:** Other make targets also respect `MODE`. For example, to run tests with the Aidbox stack: `MODE=aidbox make tests`. To stop Aidbox services: `MODE=aidbox make stop`.
**Note** `MODE=aidbox make start_from_zero` will clear the data and run on a new database. 
### Stopping and Cleanup

To stop services:
```bash
make stop
```

To remove containers:
```bash
make down
```

## Development

### Generating Test Files

To generate or regenerate test files from the implementation guide (for local development):
```bash
make generate_local
```

`make generate` and `bundle exec rake smart_health_checks:generate` build only the two WIP suites: `config.040-wip-forms.json` gives `lib/smart_health_checks_test_kit/generated/v0.4.0-wip-forms`, and `config.040-wip-multi-forms.json` gives `generated/v0.4.0-wip-multi-forms`. They also add each suite's `require_relative` line to `lib/smart_health_checks_test_kit.rb`. Commit the folders and those lines together.

The current suite, `lib/smart_health_checks_test_kit/generated/v0.4.0`, is frozen as on `main`: generation does not rewrite it. `config.040.json` stays as the record of how it was built.

Note: The Docker-based target `make generate` is intended for maintainers and may rely on internal tooling. For most contributors, use `make generate_local`.

### Running Tests

To run the test suite:
```bash
make tests
```

### Code Linting

To check code style:
```bash
make rubocop
```

To automatically fix code style issues:
```bash
make rubocop-fix
```

RuboCop also checks `lib/smart_health_checks_test_kit/generated/`, and `make generate` ends with `rubocop -A` on `lib/smart_health_checks_test_kit/`. Fix style issues in hand-written code only: edits under `generated/v0.4.0-wip-forms` and `generated/v0.4.0-wip-multi-forms` are lost on the next regeneration, and `generated/v0.4.0` must stay as on `main`.

### Building an IG Package from Source

To build an IG package from a GitHub commit:
```bash
bin/build-ig <github-repo-url> <commit-hash>
```

The script fetches the sources into ig_sources/<commit-hash>, builds the IG with the HL7 IG Publisher, and saves the package as lib/smart_health_checks_test_kit/igs/<ig-version>-<commit-hash>.tgz.

Requirements: git, curl, ruby, Java 17+ and SUSHI.

Optional environment variables:
- IG_PUBLISHER_JAR - path to an existing publisher.jar
- IG_TX - terminology server for the publisher (use n/a to skip it)

The contents of ig_sources are ignored by git.

### Full Development Restart

To stop, rebuild, and restart the application with freshly generated files for local development, run:
```bash
make stop
make down
make generate_local
make setup
make run
```

Note: The convenience target `make full_develop_restart` uses the Docker-based generator and may rely on maintainer-only tooling. If it fails, use the sequence above.

## Configuration

The project configuration is stored in `config.json`. Key configuration options include:

- Implementation Guide (IG) details
- Terminology server URL
- Profile configurations
- Resource configurations

At runtime, the terminology server URL is also configurable via the `TX_SERVER_URL` environment variable in `compose.yaml` (defaults to https://tx.dev.hl7.org.au/fhir). You can override it by creating a Docker Compose override file or by editing `compose.yaml`.

## Project Structure

- `lib/smart_health_checks_test_kit/`: Main test kit code
  - `generated/`: Generated test files based on the implementation guide, one folder per suite
  - `igs/`: Implementation Guide packages and related files used by the validator
  - `questionnaire_generator/`: Generator of the questionnaire item tests, run during generation
  - `populate_test.rb`, `questionnaire_tests/`: Run-time code the generated questionnaire item tests call
- `bin/build-ig`: Builds an IG package from a GitHub commit
- `ig_sources/`: Sources and builds for bin/build-ig

## Docker Services

The project uses several Docker services:

- `inferno`: The main application
- `inferno-worker`: Background worker using Sidekiq
- `validator-api`: FHIR validator — **HAPI** (default, `compose.yaml`) or **Aidbox** (`MODE=aidbox`, `compose.aidbox.yaml`). In Aidbox mode, `validator-api-worker` (aidbox-validator) also runs.
- `nginx`: Web server that proxies requests
- `redis`: Used for caching and background job queuing
- `postgres`: Database for storing test results

## License

This project is licensed under the Apache License, Version 2.0 - see the [LICENSE](LICENSE) file for details.

## Links

- [Smart Health Checks Implementation Guide](https://build.fhir.org/ig/aehrc/smart-forms-ig/index.html)
- [Report Issues](https://github.com/aehrc/smart-health-checks-inferno/issues)


## Walkthrough: How to generate test suites through IG file. 

### Download the IG .tgz 
 
In this example, lets say we have the IG as `0.4.1.tgz` and downloaded to `lib\smart_health_checks_test_kit\igs`.

Alternatively, build the package from a commit with bin/build-ig.

### Create a new config file 

In the main folder create a new config file called `config.041.json`.

Edit the contents as required. 

Example below:
```
{
  "ig": {
    "version": "0.4.1",
    "link": "https://smartforms.csiro.au/ig/0.4.1/index.html",
    "package_archive_path": "lib/smart_health_checks_test_kit/igs/0.4.1.tgz"
  },
  "suite": {
    "rewrite_igs": "/home/igs/0.4.1.tgz"
  },
  "configs": {
    "generic": {
      "rewrite_profile_url": {
        "http://hl7.org.au/fhir/core/StructureDefinition/au-core-patient": "http://hl7.org.au/fhir/core/StructureDefinition/au-core-patient|2.0.0-ballot",
        "http://hl7.org.au/fhir/core/StructureDefinition/au-core-encounter": "http://hl7.org.au/fhir/core/StructureDefinition/au-core-encounter|2.0.0-ballot",
        "http://hl7.org.au/fhir/core/StructureDefinition/au-core-location": "http://hl7.org.au/fhir/core/StructureDefinition/au-core-location|2.0.0-ballot",
        "http://hl7.org.au/fhir/core/StructureDefinition/au-core-practitioner": "http://hl7.org.au/fhir/core/StructureDefinition/au-core-practitioner|2.0.0-ballot",
        "http://hl7.org.au/fhir/core/StructureDefinition/au-core-practitionerrole": "http://hl7.org.au/fhir/core/StructureDefinition/au-core-practitionerrole|2.0.0-ballot",
        "http://hl7.org.au/fhir/core/StructureDefinition/au-core-organization": "http://hl7.org.au/fhir/core/StructureDefinition/au-core-organization|2.0.0-ballot",
        "http://hl7.org.au/fhir/core/StructureDefinition/au-core-relatedperson": "http://hl7.org.au/fhir/core/StructureDefinition/au-core-relatedperson|2.0.0-ballot",
        "http://hl7.org.au/fhir/core/StructureDefinition/au-core-diagnosticresult-path": "http://hl7.org.au/fhir/core/StructureDefinition/au-core-diagnosticresult-path|2.0.0-ballot",
        "http://hl7.org.au/fhir/StructureDefinition/au-specimen": "http://hl7.org.au/fhir/StructureDefinition/au-specimen|5.1.0-preview"
      }
    }
  }
}

```

### Modify the Rakefile 

In the main folder, modify the Rakefile's `namespace :smart_health_checks do` section  to include the newly created config file. 


>    config_files = ['./config.041.json']

### Modify `resources/init-bundle.json` (if using Aidbox)
Add an `AidboxMigration` entry to include the new IG in the setup. Aidbox loads this
transaction bundle on startup via the `BOX_INIT_BUNDLE` env var (see `env/aidbox`).
```json
{
  "fullUrl": "urn:uuid:AidboxMigration:smart-health-checks-ig-0-4-1",
  "request": {
    "method": "POST",
    "url": "AidboxMigration",
    "ifNoneExist": "id=smart-health-checks-ig-0-4-1"
  },
  "resource": {
    "resourceType": "AidboxMigration",
    "id": "smart-health-checks-ig-0-4-1",
    "status": "to-run",
    "action": "far-migration-fhir-package-install",
    "params": {
      "resourceType": "Parameters",
      "parameter": [
        { "name": "package", "valueString": "file:///resources/igs/0.4.1.tgz" }
      ]
    }
  }
}
```
### Delete any previously generated files

Under `lib\smart_health_checks_test_kit\generated`, delete the files that were created in previous sessions. Keep the `v0.4.0` folder: that suite is frozen, and generation does not create it again.

### Perform cleanup and generate resouces 

> make stop

> make down

> make setup

> make generate

> make setup

> make run


Note: If using Aidbox, use MODE=aidbox infront of the make commands


