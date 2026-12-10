class CleanupEntriesJob < ApplicationJob
  queue_as :default

  def perform
    Entry.purge_expired
  end
end
