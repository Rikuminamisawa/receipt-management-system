class AddLineidToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :lineid, :string
  end
end
