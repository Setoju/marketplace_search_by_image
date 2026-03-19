class PurgeImageSearchMetadataJob < ApplicationJob
  queue_as :default

  def perform
    cutoff = 30.days.ago

    OutboundClickEvent.where("clicked_at < ?", cutoff).delete_all
    ProductCandidate.joins(:image_search_request).where("image_search_requests.submitted_at < ?", cutoff).delete_all
    SearchResultSet.joins(:image_search_request).where("image_search_requests.submitted_at < ?", cutoff).delete_all
    ImageSearchRequest.where("submitted_at < ?", cutoff).delete_all
  end
end
