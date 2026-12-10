module Entry::Expirable
  extend ActiveSupport::Concern

  RETENTION = 90.days
  PURGE_BATCH_SIZE = 1000

  included do
    scope :expired, -> { where(created_at: ...RETENTION.ago).where.not(id: UserEntryState.pinned.select(:entry_id)) }
  end

  class_methods do
    def purge_expired(batch_size: PURGE_BATCH_SIZE)
      purged = 0

      loop do
        count = purge_expired_batch(batch_size)
        break if count.zero?

        purged += count
      end

      Rails.logger.info("Entry.purge_expired: deleted #{purged} old entries")
      Heartbeat.beat("entries.purge_expired")
      purged
    end

    private
      def purge_expired_batch(batch_size)
        transaction do
          ids = expired.limit(batch_size).pluck(:id)
          UserEntryState.where(entry_id: ids).delete_all
          where(id: ids).delete_all
        end
      end
  end
end
