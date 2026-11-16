# frozen_string_literal: true

module Admin
  class SettingsController < BaseController
    def show
      @setting = SiteSetting.current
    end

    def update
      @setting = SiteSetting.current
      if @setting.update(setting_params)
        redirect_to admin_settings_path, notice: 'Settings saved'
      else
        render :show, status: :unprocessable_entity
      end
    end

    def clear_google_oauth
      SiteSetting.current.clear_google_oauth!
      redirect_to admin_settings_path, notice: 'Google Client ID, Secret і Redirect URI видалено'
    end

    def clear_autoria_api_secret
      SiteSetting.current.clear_autoria_api_secret!
      redirect_to admin_settings_path, notice: 'Autoria API secret видалено'
    end

    def clear_google_sheets
      SiteSetting.current.clear_google_sheets!
      redirect_to admin_settings_path, notice: 'Google Sheets JSON видалено'
    end

    def sync_news_links
      unless GoogleSheets::Config.configured?
        redirect_to admin_settings_path, alert: 'Додайте JSON service account у налаштуваннях'
        return
      end

      GoogleSheets::NewsLinks.new.sync_all!
      redirect_to admin_settings_path, notice: 'All live news links were sent to Google Sheets'
    rescue Google::Apis::Error, GoogleSheets::Client::Error => e
      redirect_to admin_settings_path, alert: GoogleSheets::ErrorMessage.from(e)
    end

    private

    def setting_params
      permitted = params.require(:site_setting).permit(
        :google_sheets_service_account_json,
        :autoria_api_secret,
        :google_client_id,
        :google_client_secret,
        :google_redirect_uri
      )
      permitted.delete(:google_sheets_service_account_json) if permitted[:google_sheets_service_account_json].blank?
      permitted.delete(:autoria_api_secret) if permitted[:autoria_api_secret].blank?
      permitted.delete(:google_client_secret) if permitted[:google_client_secret].blank?
      permitted
    end
  end
end
