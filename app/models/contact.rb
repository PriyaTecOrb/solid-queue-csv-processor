class Contact < ApplicationRecord
	validates :name, presence: true
	validates :email, presence: true, uniqueness: true, 
					format: { with: URI::MailTo::EMAIL_REGEXP }
	validates :phone, format: { with: /\A\d{3}-\d{3}-\d{4}\z/, message: "must be XXX-XXX-XXXX" }, 
					allow_blank: true

	scope :recent, -> { order(created_at: :desc) }
	scope :created_after, ->(date) { where('created_at >= ?', date) }
end
