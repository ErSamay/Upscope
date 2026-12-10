# expect { ... }.to not_change(User, :count).and not_change(Account, :count)
RSpec::Matchers.define_negated_matcher :not_change, :change
RSpec::Matchers.define_negated_matcher :not_include, :include
