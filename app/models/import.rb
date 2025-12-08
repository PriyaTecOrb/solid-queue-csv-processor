class Import < ApplicationRecord
	has_one_attached :file
	has_one_attached :error_report

	validates :filename, presence: true

	enum :status, { pending: 'pending', processing: 'processing', completed: 'completed', failed: 'failed' }, default: :pending

	def progress_percentage
		return 0 if total_rows.zero?
		((processed_rows.to_f / total_rows) * 100).round(2)
	end

	def duration
		return nil unless completed? || failed?
		(updated_at - created_at).round(2)
	end

	broadcasts_to ->(import) { "imports" }, inserts_by: :prepend
end
