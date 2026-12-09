module Monitoring
  # Deletes a check. Raw check_results (spec 005) have no foreign key and age out with their partition.
  # Tables with a foreign key to checks use on_delete: :cascade.
  class DestroyCheck
    def initialize(check)
      @check = check
    end

    def call
      @check.destroy!
    end
  end
end
