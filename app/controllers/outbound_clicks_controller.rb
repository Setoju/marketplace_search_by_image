class OutboundClicksController < ApplicationController
  protect_from_forgery with: :null_session

  def create
    OutboundClickEvent.create!(
      image_search_request_id: params[:request_id],
      marketplace_code: params[:marketplace],
      destination_url: params[:url],
      clicked_at: Time.current
    )

    head :created
  rescue ActiveRecord::RecordInvalid
    head :unprocessable_entity
  end
end
