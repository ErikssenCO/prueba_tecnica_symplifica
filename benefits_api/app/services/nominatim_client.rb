require "httparty"
require "nokogiri"

class NominatimClient
  include HTTParty

  base_uri ENV.fetch("NOMINATIM_BASE_URL", "https://nominatim.openstreetmap.org")
  default_timeout 5

  headers "User-Agent" => ENV.fetch("NOMINATIM_USER_AGENT", "benefits-api/1.0")

  CACHE_TTL = 30.days

  class << self
    def geocode(city)
      return nil if city.blank?

      Rails.cache.fetch(cache_key(city), expires_in: CACHE_TTL) do
        fetch_and_parse(city)
      end
    end

    private

    def fetch_and_parse(city)
      response = get("/search", query: { q: city, format: "xml", limit: 1 })
      return nil unless response.success?

      extract_place(response.body)
    rescue StandardError => e
      Rails.logger.warn("[NominatimClient] geocode failed for #{city.inspect}: #{e.class}: #{e.message}")
      nil
    end

    def extract_place(xml_body)
      doc = Nokogiri::XML(xml_body)
      place = doc.at_xpath("//place")
      return nil unless place

      {
        lat:          place["lat"],
        lon:          place["lon"],
        display_name: place["display_name"]
      }
    end

    def cache_key(city)
      "nominatim:city:#{city.to_s.downcase.strip}"
    end
  end
end
