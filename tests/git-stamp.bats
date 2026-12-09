# shellcheck shell=bash

source "$BATS_TEST_DIRNAME/test_util.sh"

setup_file() {
	test_util.setup_file
	test_util.install_command stamp
}

setup() {
	test_util.cd_test
	test_util.git_init
	printf '%s\n' 'content' > tracked.txt
	git add tracked.txt
	git commit -m "Initial commit"
}

@test "replace removes older stamps with the same identifier" {
	run git stamp Issue FOO-123
	assert_success
	run git stamp --replace issue BAR-456
	assert_success

	run git log -1 --format=%B
	assert_output $'Initial commit\n\nissue BAR-456'
}

@test "propagates a failure to amend the commit" {
	git config core.hooksPath .git/hooks
	cat > .git/hooks/commit-msg <<'HOOK'
#!/bin/sh
printf '%s\n' 'the commit message hook rejected the stamp' >&2
exit 1
HOOK
	chmod +x .git/hooks/commit-msg

	run git stamp Issue FOO-123
	assert_failure
	assert_output 'the commit message hook rejected the stamp'

	run git log -1 --format=%B
	assert_success
	assert_output 'Initial commit'
}
