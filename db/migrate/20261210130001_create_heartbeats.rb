class CreateHeartbeats < ActiveRecord::Migration[8.1]
  def change
    create_table :heartbeats do |t|
      t.string :name, null: false, index: { unique: true }
      t.datetime :beat_at, null: false
      t.timestamps
    end
  end
end
