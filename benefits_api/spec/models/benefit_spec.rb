require 'rails_helper'

RSpec.describe Benefit, type: :model do
  describe "validations" do
    it { is_expected.to validate_presence_of(:employee_id) }
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:value) }
    it { is_expected.to validate_numericality_of(:employee_id).only_integer.is_greater_than(0) }
    it { is_expected.to validate_numericality_of(:value).is_greater_than_or_equal_to(0) }
  end

  describe "factory" do
    it "produces a valid benefit" do
      expect(build(:benefit)).to be_valid
    end
  end

  describe "soft delete (discard)" do
    let(:benefit) { create(:benefit) }

    it "does not appear in .kept after discard" do
      benefit.discard
      expect(Benefit.kept).not_to include(benefit)
      expect(Benefit.discarded).to include(benefit)
    end

    it "discarded? reflects the state" do
      expect { benefit.discard }.to change(benefit, :discarded?).from(false).to(true)
    end

    it "undiscard restores it" do
      benefit.discard
      expect { benefit.undiscard }.to change(benefit, :discarded?).from(true).to(false)
    end
  end
end
