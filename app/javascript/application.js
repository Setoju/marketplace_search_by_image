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

const parsePrice = (rawPrice) => {
	const normalized = String(rawPrice || "").replaceAll(" ", "").replace(",", ".")
	const match = normalized.match(/\d+(?:\.\d+)?/)
	return match ? Number(match[0]) : -Infinity
}

const applyResultFilters = () => {
	const marketplacePicker = document.getElementById("marketplace_filter")
	const sortPicker = document.getElementById("sort_by")
	const resultsGrid = document.getElementById("results_grid")
	const emptyState = document.getElementById("filtered_empty_state")

	if (!marketplacePicker || !sortPicker || !resultsGrid || !emptyState) return

	const selectedMarketplace = marketplacePicker.value
	const selectedSort = sortPicker.value
	const cards = Array.from(resultsGrid.querySelectorAll(".result-card"))

	const visibleCards = cards.filter((card) => {
		if (selectedMarketplace === "all") return true

		const marketplace = (card.dataset.marketplace || "").toLowerCase()
		return marketplace.includes(selectedMarketplace)
	})

	const sortedCards = visibleCards.sort((a, b) => {
  		const priceA = parsePrice(a.dataset.price);
  		const priceB = parsePrice(b.dataset.price);
  		const rankA = Number(a.dataset.rank || 0);
  		const rankB = Number(b.dataset.rank || 0);

  		if (selectedSort === "price_desc") {
    		return priceB - priceA;
  		}

  		if (selectedSort === "price_asc") {
    		return priceA - priceB;
  		}

  		return rankA - rankB;
	});

	cards.forEach((card) => {
		card.style.display = "none"
	})

	sortedCards.forEach((card) => {
		card.style.display = ""
		resultsGrid.appendChild(card)
	})

	emptyState.classList.toggle("hidden", sortedCards.length > 0)
}

document.addEventListener("turbo:load", () => {
	const marketplacePicker = document.getElementById("marketplace_filter")
	const sortPicker = document.getElementById("sort_by")
	if (!marketplacePicker || !sortPicker) return

	marketplacePicker.addEventListener("change", applyResultFilters)
	sortPicker.addEventListener("change", applyResultFilters)
	applyResultFilters()
})
