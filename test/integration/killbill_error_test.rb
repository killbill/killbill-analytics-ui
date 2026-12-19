# frozen_string_literal: true

require 'test_helper'
require 'minitest/mock'

# Kill Bill error bodies are read by Net::HTTP as ASCII-8BIT. When they are not JSON (e.g. the Tomcat HTML 404 page
# returned when the Analytics plugin isn't installed) and contain non-ASCII characters, the error message stored in
# the flash used to break the session cookie serialization (JSON::GeneratorError -> HTTP 500).
class KillbillErrorTest < ActionDispatch::IntegrationTest
  FakeResponse = Struct.new(:code, :body)

  TITLE = 'HTTP Status 404 – Not Found'

  test 'dashboard handles a non UTF-8 Kill Bill error body' do
    with_kill_bill_error do
      get '/kanaui/dashboard'
    end

    assert_response :not_found
    assert_includes response.body, TITLE
    assert_includes flash[:error], TITLE
  end

  test 'redirects to the dashboard with a non UTF-8 Kill Bill error body in the flash' do
    with_kill_bill_error do
      get '/kanaui/reports'
    end

    assert_redirected_to '/kanaui/dashboard'
    assert_equal Encoding::UTF_8, flash[:error].encoding
    assert_includes flash[:error], TITLE
  end

  test 'returns the error as JSON with a non UTF-8 Kill Bill error body' do
    with_kill_bill_error do
      get '/kanaui/dashboard/available_reports', params: { format: 'json' }
    end

    assert_response :not_found
    assert_includes response.parsed_body['message'], TITLE
  end

  private

  def with_kill_bill_error(&)
    body = "<!doctype html><html lang=\"en\"><head><title>#{TITLE}</title></head><body></body></html>".b
    error = KillBillClient::API::NotFound.new(nil, FakeResponse.new('404', body))
    Kanaui::DashboardHelper::DashboardApi.stub(:available_reports, ->(*_args) { raise error }, &)
  end
end
