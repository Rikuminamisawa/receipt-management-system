class CreateYearlyPlans < ActiveRecord::Migration[6.1]
  def change
    create_table :yearly_plans do |t|
      t.integer :year, null: false
      t.string :purpose, null: false
      t.integer :budget, null: false
      t.integer :leftover
      t.references :group, foreign_key: true
      t.timestamps
    end
  end
end