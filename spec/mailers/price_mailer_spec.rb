require "rails_helper"

RSpec.describe PriceMailer do
  let(:product) do
    Product.create!(
      name: "Baly",
      slug: "baly",
      url: "https://example.com/baly"
    )
  end

  let(:market) do
    double(
      "market",
      store_name: "Simão Doces"
    )
  end

  before do
    ENV["PRICE_ALERT_EMAIL"] = "me@example.com"

    allow(PriceTracker::Markets).to receive(:for).and_return(market)
    allow(market).to receive(:fetch_html)
  end

  it "builds the price_changed email" do
    mail = described_class.price_changed(product, 450, 490)

    expect(mail.to).to eq([ "me@example.com" ])
    expect(mail.subject).to include("Baly")
    expect(mail.body.encoded).to include("R$ 4,50").and include("R$ 4,90")
  end

  it "builds the failed email" do
    mail = described_class.failed(product, "boom")

    expect(mail.to).to eq([ "me@example.com" ])
    expect(mail.body.encoded).to include("boom")
  end

  it "builds the club_offer email" do
    mail = described_class.club_offer(product, 149, 195)

    expect(mail.to).to eq([ "me@example.com" ])
    expect(mail.subject).to include("clube")
    expect(mail.body.encoded).to include("R$ 1,49").and include("R$ 1,95")
  end

  describe ".price_report" do
    it "uses the latest persisted price check" do
      product.price_checks.create!(
        status: "ok",
        price_cents: 450,
        club_price_cents: 399,
        checked_at: 2.hours.ago
      )

      product.price_checks.create!(
        status: "ok",
        price_cents: 490,
        club_price_cents: 450,
        checked_at: 1.hour.ago
      )

      mail = described_class.price_report(Product.where(id: product.id))

      expect(mail.to).to eq([ "me@example.com" ])
      expect(mail.subject).to eq("Relatório de preços atuais")
      expect(mail.body.encoded).to include("R$ 4,90")
      expect(mail.body.encoded).to include("R$ 4,50")
      expect(mail.body.encoded).not_to include("R$ 3,99")
    end

    it "reports unavailable products" do
      product.price_checks.create!(
        status: "unavailable",
        checked_at: Time.current
      )

      mail = described_class.price_report(Product.where(id: product.id))

      expect(mail.body.encoded).to include("Indisponível")
    end

    it "reports failed checks" do
      product.price_checks.create!(
        status: "error",
        error_message: "connection timed out",
        checked_at: Time.current
      )

      mail = described_class.price_report(Product.where(id: product.id))

      expect(mail.body.encoded).to include("connection timed out")
    end

    it "reports products without previous checks" do
      mail = described_class.price_report(Product.where(id: product.id))

      expect(mail.body.encoded).to include("Nenhuma consulta realizada")
    end

    it "does not fetch product pages again" do
      product.price_checks.create!(
        status: "ok",
        price_cents: 490,
        checked_at: Time.current
      )

      described_class.price_report(Product.where(id: product.id))

      expect(market).not_to have_received(:fetch_html)
    end
  end
end
