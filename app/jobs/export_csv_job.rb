require 'csv'
class ExportCsvJob < ApplicationJob
  queue_as :exports
  
  retry_on StandardError, wait: :exponentially_longer, attempts: 3

  def perform(export_id)
    export = Export.find(export_id)
    export.update!(status: :processing)

    # Build query based on filters
    contacts = Contact.all
    
    if export.filters['created_after'].present?
      contacts = contacts.created_after(export.filters['created_after'])
    end

    if export.filters['search'].present?
      search = export.filters['search']
      contacts = contacts.where(
        "name LIKE ? OR email LIKE ? OR company LIKE ?",
        "%#{search}%", "%#{search}%", "%#{search}%"
      )
    end

    total = contacts.count
    export.update!(total_records: total)

    # Generate CSV
    csv_data = CSV.generate(headers: true) do |csv|
      csv << ['Name', 'Email', 'Phone', 'Company', 'Notes', 'Created At']
      
      contacts.find_each.with_index do |contact, index|
        csv << [
          contact.name,
          contact.email,
          contact.phone,
          contact.company,
          contact.notes,
          contact.created_at.strftime('%Y-%m-%d %H:%M:%S')
        ]

        # Simulate processing time for demo
        sleep(0.01) if Rails.env.development?
      end
    end

    # Attach file
    export.file.attach(
      io: StringIO.new(csv_data),
      filename: export.filename,
      content_type: 'text/csv'
    )

    export.update!(status: :completed)
    broadcast_completion(export)

  rescue => e
    export.update!(
      status: :failed,
      error_message: e.message
    )
    raise
  end

  private

  def broadcast_completion(export)
    Turbo::StreamsChannel.broadcast_replace_to(
      "exports",
      target: "export_#{export.id}",
      partial: "exports/export",
      locals: { export: export }
    )

    Turbo::StreamsChannel.broadcast_append_to(
      "notifications",
      target: "notifications",
      partial: "shared/notification",
      locals: { 
        message: "Export '#{export.filename}' is ready for download!",
        type: "success"
      }
    )
  end
end