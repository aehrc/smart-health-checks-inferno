# Changelog

## Unreleased

### Changed

- The 15 groups that hold form item tests now show two sub-groups: `FHIR API`, which holds the tests that send requests, and `Form items`, which holds the form item tests. The parent group keeps the only run button, and running it runs both sub-groups.
- Test ids in those groups gain a sub-group segment, `fhir_api` or `form_items`. Update any saved links or scripts that use the old ids. The Form Items Summary still lists all 101 form item tests, with numbers that include the `Form items` sub-group.
- Create and update form item tests repeat the result of the matching create or update test in the `FHIR API` sub-group.
