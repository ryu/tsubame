class CreateIncidents < ActiveRecord::Migration[8.1]
  def change
    create_table :incidents do |t|
      t.string :error_class, null: false
      t.text :message
      t.string :source
      t.timestamps
    end
    add_index :incidents, :created_at
  end
end
