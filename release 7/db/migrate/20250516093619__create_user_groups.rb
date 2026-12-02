class CreateUserGroups < ActiveRecord::Migration[6.1]
  def change
      create_table :user_groups do |k|
      k.references :user, foreign_key: true, index: true
      k.references :group, foreign_key: true, index: true
    end
  end
end
