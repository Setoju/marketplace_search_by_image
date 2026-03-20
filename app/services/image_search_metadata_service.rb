class ImageSearchMetadataService < ApplicationService
  def initialize(request_record:, aggregation_result:, no_results:)
    @request_record = request_record
    @aggregation_result = aggregation_result
    @no_results = no_results
  end

  def call
    result_set = SearchResultSet.create!(
      image_search_request: request_record,
      providers_attempted_count: aggregation_result[:providers_attempted_count],
      providers_succeeded_count: aggregation_result[:providers_succeeded_count],
      total_candidates_count: aggregation_result[:items].length,
      returned_candidates_count: aggregation_result[:items].length,
      no_results: no_results,
      completed_at: Time.current
    )

    aggregation_result[:items].each do |item|
      ProductCandidate.create!(item.merge(image_search_request: request_record))
    end

    result_set
  end

  private

  attr_reader :request_record, :aggregation_result, :no_results
end
