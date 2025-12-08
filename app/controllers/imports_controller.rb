class ImportsController < ApplicationController

  def index
    @imports = Import.order(created_at: :desc).limit(20)
    @recent_contacts = Contact.recent.limit(5)
  end

  def new
    @import = Import.new
  end

  def create
    @import = Import.new(import_params)
    @import.filename = import_params[:file].original_filename
    @import.total_rows = 0
    @import.processed_rows = 0
    @import.successful_rows = 0
    @import.failed_rows = 0

    if @import.save
      ImportCsvJob.perform_later(@import.id)
      
      redirect_to imports_path, notice: "Import queued successfully! Processing #{@import.filename}..."
    else
      render :new, status: :unprocessable_entity
    end
  end

	def retry
    @import = Import.find(params[:id])
    @import.update!(status: :pending, processed_rows: 0, successful_rows: 0, failed_rows: 0)
    
    ImportCsvJob.perform_later(@import.id)
    
    redirect_to imports_path, notice: "Retrying import..."
  end

  def download_errors
    @import = Import.find(params[:id])
    
    if @import.error_report.attached?
      redirect_to rails_blob_path(@import.error_report, disposition: "attachment")
    else
      redirect_to imports_path, alert: "No error report available"
    end
  end

  private

  def import_params
    params.require(:import).permit(:file)
  end
end
