class ImageSearchesController < ApplicationController
  def new
    reset_state
  end

  def create
    result = ProcessRequest.call(
      uploaded_file: params[:image],
      client_ip: request.remote_ip
    )

    apply_result(result)

    render :new, status: resolve_status(result)
  end

  private

  def reset_state
    @request = nil
    @results = []
    @status = nil
    @query_description = nil
    @errors = []
  end

  def apply_result(result)
    @request = result.request_id
    @results = result.results
    @status = result.status
    @query_description = result.query_description
    @errors = result.errors
  end

  def resolve_status(result)
    return :bad_request if result.errors.any? && result.request_id.nil?
  end
end