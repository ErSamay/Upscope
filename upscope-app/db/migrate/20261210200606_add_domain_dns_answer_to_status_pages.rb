# What DNS returned at the last custom domain check (spec 022), shown on the card while it is not verified.
class AddDomainDnsAnswerToStatusPages < ActiveRecord::Migration[8.1]
  def change
    add_column :status_pages, :domain_dns_answer, :string, limit: 255
  end
end
