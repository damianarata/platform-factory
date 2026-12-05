package main

import rego.v1

test_allows_small_plan if {
	count(deny) == 0 with input as {"resource_changes": [{"address": "a", "type": "github_team_membership", "change": {"actions": ["delete"]}}]}
}

test_denies_repository_deletion if {
	count(deny) == 1 with input as {"resource_changes": [{"address": "r", "type": "github_repository", "change": {"actions": ["delete"]}}]}
}

test_denies_mass_deletion if {
	changes := [{"address": sprintf("x%d", [i]), "type": "github_actions_variable", "change": {"actions": ["delete"]}} | some i in numbers.range(1, 6)]
	count(deny) == 1 with input as {"resource_changes": changes}
}
