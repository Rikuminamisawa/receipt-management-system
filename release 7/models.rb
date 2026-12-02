require 'bundler/setup'
Bundler.require

ActiveRecord::Base.establish_connection

class User < ActiveRecord::Base
    has_secure_password
    has_many :golds
    has_many :user_groups
    has_many :groups, through: :user_groups
end

class Gold < ActiveRecord::Base
    belongs_to :user
    belongs_to :group
    has_many :foods, dependent: :destroy
end

class Group < ActiveRecord::Base 
    has_many :user_groups
    has_many :golds
    has_many :plans
    has_many :users, through: :user_groups
    has_many :items
    has_many :yearly_plans

end

class Plan < ActiveRecord::Base
    belongs_to :group
end

class Food < ActiveRecord::Base
    belongs_to :gold
end

class UserGroup < ActiveRecord::Base
    belongs_to :user
    belongs_to :group
end

class TempUpload < ActiveRecord::Base
  validates :user_id, presence: true, uniqueness: true
  validates :image_path, presence: true
end

class UserState < ActiveRecord::Base
    belongs_to :user, primary_key: :lineid, foreign_key: :user_id
end
class Item < ActiveRecord::Base
    belongs_to :group
end
class YearlyPlan < ActiveRecord::Base
  belongs_to :group
end
