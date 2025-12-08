class DashboardController < ApplicationController

  def index
    @total_contacts = Contact.count
    @recent_imports = Import.order(created_at: :desc).limit(5)
    @recent_exports = Export.order(created_at: :desc).limit(5)
    @pending_jobs = Import.pending.count + Export.pending.count
    @processing_jobs = Import.processing.count + Export.processing.count
  end
end
