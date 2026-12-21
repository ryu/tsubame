require "test_helper"
require "open3"
require "tmpdir"

class AgentCommitCheckTest < ActiveSupport::TestCase
  HOOK = Rails.root.join("bin/agent-commit-check").to_s

  setup do
    @repo = File.realpath(Dir.mktmpdir)
    git "init", "--quiet"
    write "bin/ci", "#!/bin/sh\nexit 0\n", mode: 0o755
    %w[ a.rb b.rb lib/c.rb ].each { |path| write path, "x = 1\n" }
  end

  teardown { FileUtils.rm_rf(@repo) }

  test "blocks a selective commit that would sweep in files staged earlier" do
    git "add", "a.rb"
    status, message = hook("git add b.rb && git commit -m 'Only b'")

    assert_equal 2, status
    assert_includes message, "a.rb"
  end

  test "blocks the same commit written with a heredoc message" do
    git "add", "a.rb"
    git "-c", "user.name=t", "-c", "user.email=t@example.com", "commit", "--quiet", "-m", "base"
    git "rm", "--quiet", "a.rb"
    status, message = hook(<<~SH)
      git add b.rb lib/c.rb && git commit -q -F - <<'EOF'
      Fix the reader, which didn't stop

      It's covered by a test now; git add -A was not used.
      EOF
    SH

    assert_equal 2, status
    assert_includes message, "a.rb"
  end

  test "allows a selective commit when nothing else is staged" do
    status, = hook("git add b.rb lib && git commit -m 'b and lib'")

    assert_equal 0, status
  end

  test "allows staging everything, committing everything, or staging the earlier file again" do
    git "add", "a.rb"

    assert_equal 0, hook("git add -A && git commit -m all").first
    assert_equal 0, hook("git add b.rb && git commit -am all").first
    assert_equal 0, hook("git add a.rb b.rb && git commit -m both").first
  end

  test "resolves paths from a subdirectory against the repository root" do
    git "add", "a.rb"
    status, message = hook("git add c.rb && git commit -m c", cwd: File.join(@repo, "lib"))

    assert_equal 2, status
    assert_includes message, "a.rb"
    assert_no_match(/^  lib\/c\.rb$/, message)
  end

  test "blocks a commit while bin/ci fails" do
    write "bin/ci", "#!/bin/sh\necho '❌ Tests: Rails failed'\nexit 1\n", mode: 0o755
    status, message = hook("git commit -m x")

    assert_equal 2, status
    assert_includes message, "Tests: Rails failed"
  end

  test "reads separators inside a quoted message as part of the message" do
    write "bin/ci", "#!/bin/sh\necho '❌ Tests: Rails failed'\nexit 1\n", mode: 0o755

    assert_equal 2, hook(%(git commit -m "Fix a; then b && c")).first
  end

  test "ignores commands that do not commit" do
    write "bin/ci", "#!/bin/sh\nexit 1\n", mode: 0o755

    assert_equal 0, hook("git log --grep commit && echo 'git commit'").first
  end

  private
    def git(*args)
      system("git", "-C", @repo, *args, exception: true)
    end

    def write(path, content, mode: 0o644)
      full = File.join(@repo, path)
      FileUtils.mkdir_p(File.dirname(full))
      File.write(full, content)
      File.chmod(mode, full)
    end

    def hook(command, cwd: @repo)
      _, error, status = Open3.capture3(HOOK, stdin_data: { cwd: cwd, tool_input: { command: command } }.to_json)
      [ status.exitstatus, error ]
    end
end
