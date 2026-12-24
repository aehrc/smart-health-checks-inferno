# Changelog

## Unreleased

### Added

- A second suite, `Smart Health Checks v0.4.0-wip-forms` (`smart_health_checks_v040_wip_forms`), for the unfinished forms feature. It holds the form item tests and the Form Items Summary described below. The current suite, `Smart Health Checks v0.4.0`, keeps its tests and ids. The server lists the WIP suite once it is generated and committed.
- A third suite, `Smart Health Checks v0.4.0-wip-multi-forms` (`smart_health_checks_v040_wip_multi_forms`), generated from `config.040-wip-multi-forms.json`. It is the WIP forms suite for two forms, the health check and an example form, `Example Vitals Check`, and shows the per-form sub-groups, search tests and Form Items Summary parts.
- A config key, `configs.generic.questionnaire_ids`, that lists the Questionnaires a suite gets form item tests for. A config without it uses `QUESTIONNAIRE_IDS`.
- Questionnaire item tests in the WIP forms suite: 101 tests, each for one item of the MBS 715 health check form, that check whether the server's data can fill or show the item, or whether the server can create or update the kind of resource the item writes back. Each test sits in the `Form items` sub-group of the group of the resource it reads, creates or updates. Its title names the form item and either the FHIR elements behind it, for example `Can populate value (Quantity) in Weight > Last result value`, or the resource it creates or updates, for example `Can create Body Weight from Weight > New result`. Six laboratory result items are tested in the Pathology Result group. See "Questionnaire item tests" in the README.
- A "Where it is defined" block in the description of each questionnaire item test. It gives the questionnaire's title and canonical URL, the path to the item, its linkId and the extension the test is based on, so that you can find the item in the Questionnaire JSON.
- An optional QuestionnaireResponse search by patient + questionnaire + status for each listed form, with that form's canonical URL. The health check form uses this search to find the last completed health check.
- A list of the Questionnaires that get form item tests, `QUESTIONNAIRE_IDS` in `lib/smart_health_checks_test_kit/questionnaire_generator/questionnaire_ids.rb`. It holds the MBS 715 health check only. When you list a second form and regenerate, each form gets its own sub-groups in `Form items`, its own tests and search, and its own part of the Form Items Summary, and the numbers and full ids of the health check tests change. Generation stops with an error when a listed form is missing or cannot be tested. See "Add a form" in the README.
- An SHC-only generator, registered in `config.basic.json`, that adds these tests on every regeneration. Generation stops with an error when a test title differs from `lib/smart_health_checks_test_kit/questionnaire_generator/test_names.yml`.

### Changed

- In the WIP forms suite, the 15 groups that hold form item tests show two sub-groups: `FHIR API`, which holds the tests that send requests, and `Form items`, which holds the form item tests. The parent group keeps the only run button, and running it runs both sub-groups.
- Test ids in the WIP forms suite start with `smart_health_checks_v040_wip_forms`, and in those groups they have a sub-group segment, `fhir_api` or `form_items`. Saved links and scripts that use the ids of the current suite keep working. The Form Items Summary still lists all 101 form item tests, with numbers that include the `Form items` sub-group.
- Create and update form item tests repeat the result of the matching create or update test in the `FHIR API` sub-group.
- `bundle exec rake smart_health_checks:generate` (also run by `make generate`) builds only the two WIP suites, `generated/v0.4.0-wip-forms` from `config.040-wip-forms.json` and `generated/v0.4.0-wip-multi-forms` from `config.040-wip-multi-forms.json`. It no longer rewrites the frozen `generated/v0.4.0` suite, and `config.040.json` stays as the record of how that suite was built.
