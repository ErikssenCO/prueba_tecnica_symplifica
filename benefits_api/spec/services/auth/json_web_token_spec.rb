require 'rails_helper'

RSpec.describe Auth::JsonWebToken do
  describe ".encode / .decode" do
    it "encodes a payload and decodes it with the same data" do
      token   = described_class.encode({ sub: 42 })
      decoded = described_class.decode(token)

      expect(decoded[:sub]).to eq(42)
      expect(decoded[:exp]).to be_a(Integer)
    end

    it "adds default 24h expiration" do
      freeze_time do
        token   = described_class.encode({ sub: 1 })
        decoded = described_class.decode(token)
        expect(decoded[:exp]).to eq(24.hours.from_now.to_i)
      end
    end

    it "respects a custom expiration" do
      freeze_time do
        token   = described_class.encode({ sub: 1 }, exp: 5.minutes.from_now)
        decoded = described_class.decode(token)
        expect(decoded[:exp]).to eq(5.minutes.from_now.to_i)
      end
    end

    it "raises DecodeError with a malformed token" do
      expect { described_class.decode("not-a-token") }
        .to raise_error(Auth::JsonWebToken::DecodeError)
    end

    it "raises DecodeError with an expired token" do
      token = described_class.encode({ sub: 1 }, exp: 1.minute.ago)
      expect { described_class.decode(token) }
        .to raise_error(Auth::JsonWebToken::DecodeError)
    end

    it "raises DecodeError with a token signed with a different key" do
      foreign = JWT.encode({ sub: 1, exp: 1.hour.from_now.to_i }, "other-secret", "HS256")
      expect { described_class.decode(foreign) }
        .to raise_error(Auth::JsonWebToken::DecodeError)
    end
  end
end
