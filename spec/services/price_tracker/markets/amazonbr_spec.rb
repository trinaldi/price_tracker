RSpec.describe PriceTracker::Markets::Amazonbr do
  describe '.store_name' do
    it 'returns the store name' do
      expect(described_class.store_name).to eq('Amazon Brasil')
    end
  end

  describe '.host' do
    it 'returns the host' do
      expect(described_class.host).to eq('www.amazon.com.br')
    end
  end

  describe '.available?' do
    context 'when the product is available' do
      let(:html) do
        <<~HTML
          <div id="corePriceDisplay_desktop_feature_div">
            <div class="a-section a-spacing-none aok-align-center">
              <span class="a-text-normal">
                <span>
                  <span class="a-offscreen">R$ 129,90</span>
                </span>
              </span>
            </div>
          </div>
        HTML
      end

      it 'returns true' do
        expect(described_class.available?(html)).to be(true)
      end
    end

    context 'when the product is unavailable' do
      let(:html) do
        '<html><body>Produto indisponível</body></html>'
      end

      it 'returns false' do
        expect(described_class.available?(html)).to be(false)
      end
    end
  end

  describe '.price_cents' do
    context 'when the price is valid' do
      let(:html) do
        <<~HTML
          <div id="corePriceDisplay_desktop_feature_div">
            <div class="a-section a-spacing-none aok-align-center">
              <span class="a-text-normal">
                <span>
                  <span class="a-offscreen">R$ 129,90</span>
                </span>
              </span>
            </div>
          </div>
        HTML
      end

      it 'returns the price in cents' do
        expect(described_class.price_cents(html)).to eq(12_990)
      end
    end

    context 'when the price element is missing' do
      let(:html) do
        '<html><body>Produto indisponível</body></html>'
      end

      it 'raises ParseError' do
        expect { described_class.price_cents(html) }
          .to raise_error(
            PriceTracker::Markets::ParseError,
            'price element not found'
          )
      end
    end

    context 'when the price is zero' do
      let(:html) do
        <<~HTML
          <div id="corePriceDisplay_desktop_feature_div">
            <div class="a-section a-spacing-none aok-align-center">
              <span class="a-text-normal">
                <span>
                  <span class="a-offscreen">R$ 0,00</span>
                </span>
              </span>
            </div>
          </div>
        HTML
      end

      it 'raises ParseError' do
        expect { described_class.price_cents(html) }
          .to raise_error(
            PriceTracker::Markets::ParseError,
            'invalid price: "R$ 0,00"'
          )
      end
    end
  end
end
