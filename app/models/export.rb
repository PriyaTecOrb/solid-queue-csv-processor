class Export < ApplicationRecord
	has_one_attached :file

	validates :filename, presence: true

	enum :status, { pending: 'pending', processing: 'processing', completed: 'completed', failed: 'failed' }, default: :pending

	def file_size_human
			return 'N/A' unless file.attached?
			number_to_human_size(file.byte_size)
	end

	broadcasts_to ->(export) { "exports" }, inserts_by: :prepend
end
