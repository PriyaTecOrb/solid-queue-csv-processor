// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

// Auto-scroll notifications into view
document.addEventListener('turbo:frame-load', (event) => {
  const notifications = document.getElementById('notifications');
  if (notifications && notifications.lastElementChild) {
    notifications.lastElementChild.scrollIntoView({ behavior: 'smooth' });
  }
});

// Remove notifications after 5 seconds
document.addEventListener('turbo:load', () => {
  const notifications = document.querySelectorAll('#notifications > div');
  notifications.forEach((notification) => {
    setTimeout(() => {
      notification.style.transition = 'opacity 0.5s';
      notification.style.opacity = '0';
      setTimeout(() => notification.remove(), 500);
    }, 5000);
  });
});