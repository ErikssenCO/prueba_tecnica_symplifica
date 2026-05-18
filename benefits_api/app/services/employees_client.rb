require "httparty"

# HTTP client for the external employees-api microservice.
#
# Endpoints in employees-api:
#   GET  /api/employees       -> list all employees
#   POST /api/employees       -> create employee
#
# There is no GET /api/employees/:id, so #find loads the full list and
# filters in memory. Results are cached per-process for the configured TTL
# to avoid hammering the upstream on hot paths.
class EmployeesClient
  include HTTParty

  class Error          < StandardError; end
  class NotFound       < Error; end
  class ValidationError < Error
    attr_reader :field_errors
    def initialize(message, field_errors = [])
      super(message)
      @field_errors = field_errors
    end
  end

  base_uri ENV.fetch("EMPLOYEES_API_URL", "http://localhost:8090")
  default_timeout 5
  headers "Accept" => "application/json", "Content-Type" => "application/json"

  CACHE_KEY = "employees_client/list".freeze
  CACHE_TTL = 30.seconds

  class << self
    def list(force_refresh: false)
      Rails.cache.delete(CACHE_KEY) if force_refresh

      Rails.cache.fetch(CACHE_KEY, expires_in: CACHE_TTL) do
        response = get("/api/employees")
        handle!(response)
        Array(response.parsed_response)
      end
    end

    def find(id)
      list.find { |e| e["id"].to_i == id.to_i } or
        raise NotFound, "Employee #{id} not found in employees-api"
    end

    def exists?(id)
      find(id)
      true
    rescue NotFound
      false
    end

    def create(attrs)
      response = post("/api/employees", body: attrs.to_json)
      handle!(response)
      response.parsed_response
    end

    private

    def handle!(response)
      return if response.success?

      body = response.parsed_response.is_a?(Hash) ? response.parsed_response : {}

      case response.code
      when 400, 422
        raise ValidationError.new(body["message"] || "Validation error", Array(body["fieldErrors"]))
      when 404
        raise NotFound, body["message"] || "Resource not found"
      else
        raise Error, "employees-api responded #{response.code}: #{body['message'] || response.body}"
      end
    end
  end
end
