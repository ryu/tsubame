require "test_helper"

class EntryStateModelTest < ActiveSupport::TestCase
  Model = Struct.new(:entries, :read, :pinned) do
    def duplicates_of(ids)
      urls = ids.filter_map { |id| entries[id][:content_url] }
      entries.select { |id, entry| urls.include?(entry[:content_url]) && !ids.include?(id) }.keys
    end

    def read!(user, ids)
      read[user] |= ids
    end
  end

  OPERATIONS = %i[ read pin unpin unpin_many read_feed purge ].freeze

  setup do
    @users = [ users(:one), users(:two) ]
    @feeds = Array.new(2) { |i| Feed.create!(url: "https://model#{i}.example.com/feed") }
    @users.each { |user| @feeds.each { |feed| user.subscribe_to(feed) } }
  end

  test "read, pin and purge operations in any order keep the model invariants" do
    for_all(runs: 40) do |random|
      Entry.where(feed: @feeds).find_each { |entry| entry.user_entry_states.delete_all && entry.delete }
      model = build_world(random)

      random.rand(5..25).times do
        operation = OPERATIONS.sample(random: random)
        user = @users.sample(random: random)
        apply(operation, user, model, random)
        assert_matches_model(model, "after #{operation} by #{user.email_address}")
      end
    end
  end

  private
    def build_world(random)
      urls = Array.new(3) { |i| "https://example.com/story-#{i}" }
      entries = Array.new(random.rand(3..8)) do |i|
        url = random.rand(3).zero? ? "https://example.com/unique-#{i}" : urls.sample(random: random)
        created_at = random.rand(2).zero? ? 100.days.ago : 1.day.ago
        entry = @feeds.sample(random: random).entries.create!(guid: "model-#{i}", url: url, created_at: created_at)
        [ entry.id, { feed_id: entry.feed_id, content_url: entry.content_url, old: created_at < Entry::Expirable::RETENTION.ago } ]
      end.to_h

      Model.new(entries, Hash.new { |hash, key| hash[key] = [] }, Hash.new { |hash, key| hash[key] = [] })
    end

    def apply(operation, user, model, random)
      ids = model.entries.keys
      return if ids.empty? && operation != :purge

      case operation
      when :read
        id = ids.sample(random: random)
        unless model.read[user.id].include?(id)
          model.read!(user.id, [ id ])
          model.read!(user.id, model.duplicates_of([ id ]))
        end
        user.mark_entry_as_read!(Entry.find(id))
      when :pin
        id = ids.sample(random: random)
        model.pinned[user.id] |= [ id ]
        user.pin_entry!(Entry.find(id))
      when :unpin
        id = ids.sample(random: random)
        model.pinned[user.id] -= [ id ]
        user.unpin_entry!(Entry.find(id))
      when :unpin_many
        chosen = ids.sample(random.rand(1..ids.size), random: random)
        model.pinned[user.id] -= chosen
        user.unpin_entries!(chosen)
      when :read_feed
        feed = @feeds.sample(random: random)
        unread = model.entries.select { |id, entry| entry[:feed_id] == feed.id && !model.read[user.id].include?(id) }.keys
        model.read!(user.id, unread)
        model.read!(user.id, model.duplicates_of(unread))
        user.mark_feed_entries_as_read!(feed)
      when :purge
        pinned_by_anyone = model.pinned.values.flatten
        model.entries.select { |id, entry| entry[:old] && !pinned_by_anyone.include?(id) }.each_key do |id|
          model.entries.delete(id)
          model.read.each_value { |list| list.delete(id) }
        end
        Entry.purge_expired
      end
    end

    def assert_matches_model(model, context)
      assert_equal model.entries.keys.sort, Entry.where(feed: @feeds).ids.sort, "entries #{context}"

      @users.each do |user|
        states = user.user_entry_states.where(entry_id: model.entries.keys)
        assert_equal model.read[user.id].sort, states.read.pluck(:entry_id).sort, "read state of #{user.email_address} #{context}"
        assert_equal model.pinned[user.id].sort, states.pinned.pluck(:entry_id).sort, "pins of #{user.email_address} #{context}"
      end

      assert_empty UserEntryState.where.missing(:entry), "orphaned states #{context}"
    end
end
