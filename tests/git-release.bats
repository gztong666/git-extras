# shellcheck shell=bash

source "$BATS_TEST_DIRNAME/test_util.sh"

setup_file() {
	test_util.setup_file
	test_util.install_command release
}

setup() {
	test_util.cd_test
	git init --bare "$BATS_TEST_TMPDIR/origin.git"
	test_util.git_init
	git commit --allow-empty -m 'initial'
	git remote add origin "$BATS_TEST_TMPDIR/origin.git"
	git push -u origin main
}

@test "release creates a release commit and pushes the tag and branch" {
	run git release 1.2.3 -r origin -m 'Ship it'
	assert_success

	run git log -1 --format=%s
	assert_output 'Ship it'
	run git tag --list 1.2.3
	assert_output '1.2.3'
	run git --git-dir="$BATS_TEST_TMPDIR/origin.git" rev-parse refs/tags/1.2.3
	assert_success
	run git --git-dir="$BATS_TEST_TMPDIR/origin.git" rev-parse refs/heads/main
	local_head=$(git rev-parse main)
	assert_output "$local_head"
}

@test "no-empty-commit stops before tagging when a nonempty commit is rejected" {
	printf '%s\n' 'release content' > tracked.txt
	git add tracked.txt
	git config core.hooksPath .git/hooks
	cat > .git/hooks/commit-msg <<'HOOK'
#!/bin/sh
exit 1
HOOK
	chmod +x .git/hooks/commit-msg

	run git release 1.2.3 -r origin --no-empty-commit
	assert_failure

	run git tag --list 1.2.3
	assert_output ''
	run git --git-dir="$BATS_TEST_TMPDIR/origin.git" tag --list 1.2.3
	assert_output ''
}

@test "no-empty-commit still releases an unchanged tree" {
	local original_head
	original_head=$(git rev-parse HEAD)
	run git release 1.2.3 -r origin --no-empty-commit
	assert_success

	run git rev-parse '1.2.3^{}'
	assert_output "$original_head"
}
