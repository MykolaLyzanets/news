# frozen_string_literal: true

module Admin
  class YoutubeConnectionsController < BaseController
    def index
      @connections = YoutubeConnection.order(
        Arel.sql("COALESCE(brand_labels, '')"),
        :channel_title,
        :id
      )
    end

    def edit
      @connection = YoutubeConnection.find(params[:id])
    end

    def update
      connection = YoutubeConnection.find(params[:id])
      if connection.update(connection_params)
        redirect_to admin_youtube_connections_path, notice: 'Збережено'
      else
        redirect_to admin_youtube_connections_path, alert: connection.errors.full_messages.to_sentence
      end
    end

    def clear_oauth_app
      connection = YoutubeConnection.find(params[:id])
      connection.clear_oauth_app!
      redirect_to admin_youtube_connections_path, notice: 'OAuth app (Client ID/Secret) видалено для каналу'
    end

    def disconnect
      connection = YoutubeConnection.find(params[:id])
      connection.disconnect!
      redirect_to admin_youtube_connections_path, notice: 'YouTube токени відключено'
    end

    def update_oauth
      @connection = YoutubeConnection.find(params[:id])
      @connection.assign_attributes(oauth_params)
      if @connection.save
        redirect_to admin_youtube_connections_path,
                    notice: 'Client ID і Secret збережено. Натисніть «Перепідключити» для нових дозволів.'
      else
        flash.now[:alert] = @connection.errors.full_messages.to_sentence
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def connection_params
      params.require(:youtube_connection).permit(:autoria_youtube_connection_id, :brand_labels)
    end

    def oauth_params
      permitted = params.require(:youtube_connection).permit(:google_client_id, :google_client_secret)
      permitted.delete(:google_client_secret) if permitted[:google_client_secret].blank?
      permitted
    end
  end
end
