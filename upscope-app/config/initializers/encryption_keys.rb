# Production must have the Active Record encryption keys (spec 016), or encrypted monitor secrets cannot be read or saved.
# The Docker image build runs with SECRET_KEY_BASE_DUMMY and no keys, so only that step is let through.
if Rails.env.production? && ENV["SECRET_KEY_BASE_DUMMY"].blank?
  missing = %w[AR_ENCRYPTION_PRIMARY_KEY AR_ENCRYPTION_DETERMINISTIC_KEY AR_ENCRYPTION_KEY_DERIVATION_SALT].select { ENV[it].blank? }
  raise KeyError, "Missing Active Record encryption keys: #{missing.join(', ')}" if missing.any?
end
