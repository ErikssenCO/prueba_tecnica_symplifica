require "rails_helper"

RSpec.describe NominatimClient do
  let(:base)            { ENV.fetch("NOMINATIM_BASE_URL") }
  let(:bogota_xml)      { Rails.root.join("spec/fixtures/nominatim/bogota.xml").read }
  let(:empty_xml)       { Rails.root.join("spec/fixtures/nominatim/empty.xml").read }
  let(:search_url)      { "#{base}/search" }

  before { Rails.cache.clear }

  describe ".geocode" do
    it "devuelve lat/lon/display_name parseando el XML" do
      stub_request(:get, search_url)
        .with(query: { q: "Bogotá", format: "xml", limit: "1" })
        .to_return(status: 200, body: bogota_xml, headers: { "Content-Type" => "text/xml" })

      result = described_class.geocode("Bogotá")

      expect(result).to include(
        lat:          "4.6533326",
        lon:          "-74.0836325",
        display_name: "Bogotá, RAP (Especial) Central, Colombia"
      )
    end

    it "envía el User-Agent obligatorio configurado" do
      stub = stub_request(:get, search_url)
              .with(query: hash_including(q: "Bogotá"),
                    headers: { "User-Agent" => ENV.fetch("NOMINATIM_USER_AGENT") })
              .to_return(status: 200, body: bogota_xml)

      described_class.geocode("Bogotá")
      expect(stub).to have_been_requested
    end

    it "devuelve nil cuando Nominatim no encuentra la ciudad" do
      stub_request(:get, search_url).with(query: hash_including({})).to_return(status: 200, body: empty_xml)
      expect(described_class.geocode("zzzzzzz")).to be_nil
    end

    it "devuelve nil ante 5xx (best-effort, no propaga)" do
      stub_request(:get, search_url).with(query: hash_including({})).to_return(status: 500, body: "boom")
      expect(described_class.geocode("Bogotá")).to be_nil
    end

    it "devuelve nil ante timeout (best-effort)" do
      stub_request(:get, search_url).with(query: hash_including({})).to_timeout
      expect(described_class.geocode("Bogotá")).to be_nil
    end

    it "devuelve nil sin pegarle al endpoint cuando city es blank" do
      stub = stub_request(:get, search_url).with(query: hash_including({}))
      expect(described_class.geocode(nil)).to be_nil
      expect(described_class.geocode("")).to be_nil
      expect(stub).not_to have_been_requested
    end

    it "cachea el resultado por ciudad" do
      stub = stub_request(:get, search_url).with(query: hash_including({})).to_return(status: 200, body: bogota_xml)

      3.times { described_class.geocode("Bogotá") }

      expect(stub).to have_been_requested.once
    end

    it "normaliza la clave de cache (case + whitespace)" do
      stub = stub_request(:get, search_url).with(query: hash_including({})).to_return(status: 200, body: bogota_xml)

      described_class.geocode("Bogotá")
      described_class.geocode("  bogotá  ")
      described_class.geocode("BOGOTÁ")

      expect(stub).to have_been_requested.once
    end
  end
end
