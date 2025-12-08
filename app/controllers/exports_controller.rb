class ExportsController < ApplicationController
  def index
    @exports = Export.order(created_at: :desc).page(params[:page]).per(10)
  end

  def new
    @export = Export.new
  end

  def create
    @export = Export.new
    @export.filename = "contacts_export_#{Date.today}.csv"
    @export.export_type = export_params[:export_type] || 'all'
    @export.filters = build_filters
    @export.total_records = 0
		
    if @export.save
      ExportCsvJob.perform_later(@export.id)
      
      redirect_to exports_path, notice: "Export queued successfully!"
    else
      render :new, status: :unprocessable_entity
    end
  end

	def download
    @export = Export.find(params[:id])
    
    if @export.completed? && @export.file.attached?
      redirect_to rails_blob_path(@export.file, disposition: "attachment")
    else
      redirect_to exports_path, alert: "Export not ready yet"
    end
  end

	def export_params
    params.require(:export).permit(:export_type, :created_after, :search)
  end

  def build_filters
    filters = {}
    filters['created_after'] = export_params[:created_after] if export_params[:created_after].present?
    filters['search'] = export_params[:search] if export_params[:search].present?
    filters
  end
end
