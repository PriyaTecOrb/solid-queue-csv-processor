class ContactsController < ApplicationController

  def index
    @contacts = Contact.order(created_at: :desc).page(params[:page]).per(20)
  end

  def destroy
    @contact = Contact.find(params[:id])
    @contact.destroy
    redirect_to contacts_path, notice: "Contact deleted"
  end

  def destroy_all
    Contact.destroy_all
    redirect_to contacts_path, notice: "All contacts deleted"
  end
end
