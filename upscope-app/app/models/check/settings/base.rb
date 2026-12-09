# Typed settings of one check type, stored in checks.settings (spec 011). Subclasses declare attributes and validations.
class Check::Settings::Base
  include ActiveModel::Model
  include ActiveModel::Attributes

  def self.permitted = attribute_names.map(&:to_sym)

  def to_h = attributes.compact
end
