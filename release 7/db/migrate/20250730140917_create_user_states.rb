class CreateUserStates < ActiveRecord::Migration[6.1]
  def change
    create_table :user_states do |t|
    t.string :user_id, null: false  # LINEのuserId
    t.string :state
    t.text :data
    t.timestamps
  end
    add_index :user_states, :user_id, unique: true
  end
end
