// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

document.addEventListener("click", (event) => {
	const link = event.target.closest("a[data-track-url]")
	if (!link) return

	const trackUrl = link.dataset.trackUrl
	if (!trackUrl) return

	navigator.sendBeacon(trackUrl)
})
