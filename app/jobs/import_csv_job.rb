require 'csv'
class ImportCsvJob < ApplicationJob
  queue_as :default
  
  retry_on StandardError, wait: :exponentially_longer, attempts: 3

  def perform(import_id)
    import = Import.find(import_id)
    import.update!(status: :processing)

    errors = []
    successful = 0
    failed = 0

    # Download file to temp location
    csv_file = import.file.download
    total_rows = CSV.parse(csv_file, headers: true).count
    import.update!(total_rows: total_rows)

    # Process each row
    CSV.parse(csv_file, headers: true).each_with_index do |row, index|
      begin
        Contact.create!(
          name: row['name'],
          email: row['email'],
          phone: row['phone'],
          company: row['company'],
          notes: row['notes']
        )
        successful += 1
      rescue ActiveRecord::RecordInvalid => e
        failed += 1
        errors << { row: index + 2, data: row.to_h, error: e.message }
      rescue => e
        failed += 1
        errors << { row: index + 2, data: row.to_h, error: e.message }
      end
    end

    # Update import status
    import.update!(
      status: :completed,
      successful_rows: successful,
      failed_rows: failed,
      errors: errors
    )
  end

	# Update progress every 10 rows
	if (index + 1) % 10 == 0
		import.update!(
			processed_rows: index + 1,
			successful_rows: successful,
			failed_rows: failed
		)
		broadcast_progress(import)
	end

	# Final update
	import.update!(
		processed_rows: total_rows,
		successful_rows: successful,
		failed_rows: failed,
		status: :completed,
		error_details: { errors: errors }
	)

	# Generate error report if there are errors
    generate_error_report(import, errors) if errors.any?

    broadcast_completion(import)
	rescue => e
    import.update!(
      status: :failed,
      error_message: e.message
    )
    raise	
  end

	private

  def broadcast_progress(import)
    Turbo::StreamsChannel.broadcast_replace_to(
      "imports",
      target: "import_#{import.id}",
      partial: "imports/import",
      locals: { import: import }
    )
  end

  def broadcast_completion(import)
    broadcast_progress(import)
    
    # Also broadcast notification
    Turbo::StreamsChannel.broadcast_append_to(
      "notifications",
      target: "notifications",
      partial: "shared/notification",
      locals: { 
        message: "Import '#{import.filename}' completed! #{import.successful_rows} records imported.",
        type: "success"
      }
    )
  end

	def generate_error_report(import, errors)
    csv_data = CSV.generate do |csv|
      csv << ['Row Number', 'Name', 'Email', 'Phone', 'Error']
      errors.each do |error|
        csv << [
          error[:row],
          error[:data]['name'],
          error[:data]['email'],
          error[:data]['phone'],
          error[:error]
        ]
      end
    end

    import.error_report.attach(
      io: StringIO.new(csv_data),
      filename: "errors_#{import.filename}",
      content_type: 'text/csv'
    )
  end
end