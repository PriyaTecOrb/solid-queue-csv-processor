module ApplicationHelper

  def nav_link(text, path, options = {})
    active = current_page?(path)
    classes = active ? options[:active_class] : options[:inactive_class]
    link_to text, path, class: "#{classes} #{options[:class]}"
  end
end
