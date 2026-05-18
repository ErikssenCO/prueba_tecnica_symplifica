require 'rails_helper'

RSpec.describe User, type: :model do
  describe "validaciones" do
    subject { build(:user) }

    it { is_expected.to validate_presence_of(:email) }
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_uniqueness_of(:email).case_insensitive }
    it { is_expected.to allow_value("user@example.com").for(:email) }
    it { is_expected.not_to allow_value("not-an-email").for(:email) }
    it { is_expected.to validate_length_of(:password).is_at_least(8) }
  end

  describe "factory" do
    it "produce un user válido" do
      expect(build(:user)).to be_valid
    end
  end

  describe "has_secure_password" do
    let(:user) { create(:user, password: "secret_password") }

    it "no expone la contraseña en texto plano" do
      expect(user.password_digest).to be_present
      expect(user.password_digest).not_to eq("secret_password")
    end

    it "authenticate devuelve el usuario con la contraseña correcta" do
      expect(user.authenticate("secret_password")).to eq(user)
    end

    it "authenticate devuelve false con contraseña incorrecta" do
      expect(user.authenticate("wrong")).to be false
    end
  end

  describe "normalización de email" do
    it "guarda el email en minúsculas y sin espacios" do
      user = create(:user, email: "  Test.User@Example.COM  ")
      expect(user.email).to eq("test.user@example.com")
    end

    it "rechaza duplicados con distinto casing" do
      create(:user, email: "dup@example.com")
      duplicate = build(:user, email: "DUP@example.com")
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:email]).to be_present
    end
  end
end
