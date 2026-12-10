require "test_helper"

class CleanupEntriesJobTest < ActiveJob::TestCase
  setup do
    @user = users(:one)
    @feed = feeds(:ruby_blog)
  end

  test "deletes entries past retention that nobody pinned" do
    old_entry = create_entry("old-entry", created_at: 91.days.ago)
    recent_entry = create_entry("recent-entry", created_at: 89.days.ago)
    old_pinned_entry = create_entry("old-pinned", created_at: 91.days.ago)
    UserEntryState.create!(user: @user, entry: old_pinned_entry, pinned: true)

    assert_difference "Entry.count", -1 do
      CleanupEntriesJob.perform_now
    end

    assert_not Entry.exists?(old_entry.id)
    assert Entry.exists?(recent_entry.id)
    assert Entry.exists?(old_pinned_entry.id)
  end

  test "deletes old entries that users have read, together with their read states" do
    old_read_entry = create_entry("old-read", created_at: 91.days.ago)
    read_state = UserEntryState.create!(user: @user, entry: old_read_entry, read_at: 1.day.ago)

    assert_difference -> { Entry.count } => -1, -> { UserEntryState.count } => -1 do
      CleanupEntriesJob.perform_now
    end

    assert_not UserEntryState.exists?(read_state.id)
  end

  test "keeps an old entry pinned by one user while removing another user's read state elsewhere" do
    shared = create_entry("shared-old", created_at: 91.days.ago)
    UserEntryState.create!(user: @user, entry: shared, pinned: true)
    UserEntryState.create!(user: users(:two), entry: shared, read_at: 1.day.ago)

    assert_no_difference -> { Entry.count } do
      CleanupEntriesJob.perform_now
    end

    assert_equal 2, shared.user_entry_states.count
  end

  test "does nothing when no entries are past retention" do
    create_entry("recent", created_at: 1.day.ago)

    assert_no_difference "Entry.count" do
      CleanupEntriesJob.perform_now
    end
  end

  test "deletes across multiple batches" do
    3.times do |i|
      entry = create_entry("batch-#{i}", created_at: 100.days.ago)
      UserEntryState.create!(user: @user, entry: entry, read_at: 1.day.ago)
    end

    assert_difference "Entry.count", -3 do
      assert_equal 3, Entry.purge_expired(batch_size: 2)
    end
  end

  private
    def create_entry(guid, created_at:)
      @feed.entries.create!(guid: guid, title: guid, url: "https://example.com/#{guid}", created_at: created_at)
    end
end
