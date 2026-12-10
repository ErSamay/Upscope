# One tag on one monitor (spec 025).
class Tagging < ApplicationRecord
  belongs_to :tag
  belongs_to :check
end
