package main

import rego.v1

max_deletions := 5

deletions contains rc.address if {
	some rc in input.resource_changes
	"delete" in rc.change.actions
}

deny contains msg if {
	count(deletions) > max_deletions
	msg := sprintf("plan deletes or replaces %d resources (limit %d); review it and add the allow-destroy label", [count(deletions), max_deletions])
}

deny contains msg if {
	some rc in input.resource_changes
	rc.type in {"github_repository", "github_team", "aws_ecr_repository"}
	"delete" in rc.change.actions
	msg := sprintf("%s would be deleted; review it and add the allow-destroy label", [rc.address])
}
