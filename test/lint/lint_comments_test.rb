require "test_helper"

class LintCommentsTest < ActiveSupport::TestCase
  test "string interpolation is never reported as a comment" do
    listed = `#{Rails.root.join("bin/lint-comments")} --list`.lines

    assert_empty listed.grep(/\A\S+:\d+: #\{/), "bin/lint-comments must parse Ruby (including ruby-shebang scripts) with Ripper"
  end
end
