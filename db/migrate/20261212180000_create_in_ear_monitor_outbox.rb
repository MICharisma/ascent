class CreateInEarMonitorOutbox < ActiveRecord::Migration[8.1]
  def change
    create_table :in_ear_monitor_outbox, id: :uuid, default: nil do |t|
      t.string :sub, null: false
      t.string :event, null: false
      t.jsonb :details, null: false
      t.datetime :occurred_at, null: false
      t.datetime :available_at, null: false
      t.index [:available_at, :id]
    end
  end
end
