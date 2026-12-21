require 'rails_helper'

RSpec.describe PriceTracker::Markets::Central do
  describe '.host' do
    it 'returns the market host' do
      expect(described_class.host).to eq('www.supercentralonline.com.br')
    end
  end

  describe '.available?' do
    context 'when the product is available' do
      let(:html) do
        <<~HTML
          <vip-produto>
            <div class="grid">
              <vip-produto-preco class="block m-3">
                <vip-produto-preco-valor>
                  <span data-cy="preco">R$ 5,99</span>
                </vip-produto-preco-valor>
              </vip-produto-preco>

              <button aria-label="Adicionar produto ao carrinho">
                Adicionar ao carrinho
              </button>
            </div>
          </vip-produto>
        HTML
      end

      it 'returns true' do
        expect(described_class.available?(html)).to be(true)
      end
    end

    context 'when the product is unavailable' do
      let(:html) do
        <<~HTML
          <vip-produto>
            <div class="grid">
              <p class="vip-color-error-main">Produto indisponível</p>

              <vip-button data-cy="button-avise-me">
                <button>Avise-me quando chegar</button>
              </vip-button>
            </div>
          </vip-produto>
        HTML
      end

      it 'returns false' do
        expect(described_class.available?(html)).to be(false)
      end
    end

    context 'when only carousel products have prices' do
      let(:html) do
        <<~HTML
          <vip-produto>
            <div class="grid">
              <p class="vip-color-error-main">Produto indisponível</p>

              <vip-button data-cy="button-avise-me">
                <button>Avise-me quando chegar</button>
              </vip-button>
            </div>

            <div class="carousel">
              <vip-produto-preco class="block m-3">
                <vip-produto-preco-valor>
                  <span data-cy="preco">R$ 5,99</span>
                </vip-produto-preco-valor>
              </vip-produto-preco>
            </div>
          </vip-produto>
        HTML
      end

      it 'returns false' do
        expect(described_class.available?(html)).to be(false)
      end
    end

    context 'when availability markers are missing' do
      let(:html) do
        <<~HTML
          <vip-produto>
            <div class="grid">
              <p>Informações do produto</p>
            </div>
          </vip-produto>
        HTML
      end

      it 'raises a ParseError' do
        expect {
          described_class.available?(html)
        }.to raise_error(
          PriceTracker::Markets::ParseError,
          'availability markers not found'
        )
      end
    end

    context 'when the product panel is missing' do
      it 'raises a ParseError' do
        expect {
          described_class.available?('<html><body></body></html>')
        }.to raise_error(
          PriceTracker::Markets::ParseError,
          'product panel not found'
        )
      end
    end
  end

  describe '.price_cents' do
    context 'when the price is valid' do
      let(:html) do
        <<~HTML
          <vip-produto>
            <div class="grid">
              <vip-produto-preco class="block m-3">
                <vip-produto-preco-valor>
                  <span data-cy="preco">R$ 5,99</span>
                </vip-produto-preco-valor>
              </vip-produto-preco>
            </div>
          </vip-produto>
        HTML
      end

      it 'returns the price in cents' do
        expect(described_class.price_cents(html)).to eq(599)
      end
    end

    context 'when the price contains thousands separator' do
      let(:html) do
        <<~HTML
          <vip-produto>
            <div class="grid">
              <vip-produto-preco class="block m-3">
                <vip-produto-preco-valor>
                  <span data-cy="preco">R$ 1.234,56</span>
                </vip-produto-preco-valor>
              </vip-produto-preco>
            </div>
          </vip-produto>
        HTML
      end

      it 'returns the price in cents' do
        expect(described_class.price_cents(html)).to eq(123456)
      end
    end

    context 'when the main product price is missing' do
      let(:html) do
        <<~HTML
          <vip-produto>
            <div class="grid">
              <p>Informações do produto</p>
            </div>
          </vip-produto>
        HTML
      end

      it 'raises a ParseError' do
        expect {
          described_class.price_cents(html)
        }.to raise_error(
          PriceTracker::Markets::ParseError,
          'availability markers not found'
        )
      end
    end

    context 'when the price value is missing' do
      let(:html) do
        <<~HTML
          <vip-produto>
            <div class="grid">
              <vip-produto-preco class="block m-3">
                <vip-produto-preco-valor>
                  <span data-cy="unidade">/un</span>
                </vip-produto-preco-valor>
              </vip-produto-preco>
            </div>
          </vip-produto>
        HTML
      end

      it 'raises a ParseError' do
        expect {
          described_class.price_cents(html)
        }.to raise_error(
          PriceTracker::Markets::ParseError,
          'price value not found'
        )
      end
    end

    context 'when the price is invalid' do
      let(:html) do
        <<~HTML
          <vip-produto>
            <div class="grid">
              <vip-produto-preco class="block m-3">
                <vip-produto-preco-valor>
                  <span data-cy="preco">Preço indisponível</span>
                </vip-produto-preco-valor>
              </vip-produto-preco>
            </div>
          </vip-produto>
        HTML
      end

      it 'raises a ParseError' do
        expect {
          described_class.price_cents(html)
        }.to raise_error(
          PriceTracker::Markets::ParseError,
          /invalid price/
        )
      end
    end

    context 'when the price exists only in the carousel' do
      let(:html) do
        <<~HTML
          <vip-produto>
            <div class="grid">
              <p class="vip-color-error-main">Produto indisponível</p>

              <vip-button data-cy="button-avise-me">
                <button>Avise-me quando chegar</button>
              </vip-button>
            </div>

            <div class="carousel">
              <vip-produto-preco class="block m-3">
                <vip-produto-preco-valor>
                  <span data-cy="preco">R$ 5,99</span>
                </vip-produto-preco-valor>
              </vip-produto-preco>
            </div>
          </vip-produto>
        HTML
      end

      it 'returns nil' do
        expect(described_class.price_cents(html)).to be_nil
      end
    end

    context 'when the product panel is missing' do
      it 'raises a ParseError' do
        expect {
          described_class.price_cents('<html><body></body></html>')
        }.to raise_error(
          PriceTracker::Markets::ParseError,
          'product panel not found'
        )
      end
    end
  end

  describe '.fetch_html' do
    let(:url) do
      'https://www.supercentralonline.com.br/produto/17695/energetico-baly-morango-e-pessego-473ml'
    end

    let(:browser) { double('Ferrum::Browser') }
    let(:page) { double('Ferrum::Page') }
    let(:headers) { double('Ferrum::Headers') }
    let(:html) { '<html><body>Produto renderizado</body></html>' }

    before do
      allow(Ferrum::Browser)
        .to receive(:new)
        .and_return(browser)

      allow(browser)
        .to receive(:create_page)
        .and_return(page)

      allow(browser).to receive(:quit)
      allow(page).to receive(:go_to)
      allow(page).to receive(:headers).and_return(headers)
      allow(headers).to receive(:set)
    end

    context 'when product content appears after rendering' do
      it 'waits for the content and returns the rendered HTML' do
        allow(page)
          .to receive(:at_css)
          .with(described_class::PRODUCT_CONTENT_SELECTOR)
          .and_return(nil, double('Ferrum::Node'))

        allow(Process)
          .to receive(:clock_gettime)
          .with(Process::CLOCK_MONOTONIC)
          .and_return(100.0, 100.1)

        expect(described_class)
          .to receive(:sleep)
          .with(described_class::POLL_INTERVAL)

        expect(page)
          .to receive(:evaluate)
          .with('document.documentElement.outerHTML')
          .and_return(html)

        expect(described_class.fetch_html(url)).to eq(html)
        expect(headers).to have_received(:set).with(
          'User-Agent' => described_class::USER_AGENT
        )

        expect(page).to have_received(:go_to).with(url)
        expect(browser).to have_received(:quit)
      end
    end

    context 'when product content never appears' do
      it 'raises a FetchError after the timeout' do
        allow(page)
          .to receive(:at_css)
          .with(described_class::PRODUCT_CONTENT_SELECTOR)
          .and_return(nil)

        allow(Process)
          .to receive(:clock_gettime)
          .with(Process::CLOCK_MONOTONIC)
          .and_return(100.0, 160.0)

        expect {
          described_class.fetch_html(url)
        }.to raise_error(
          PriceTracker::Fetcher::FetchError,
          'timed out waiting for product content'
        )

        expect(browser).to have_received(:quit)
      end
    end

    context 'when Ferrum raises an error' do
      it 'converts the error into a FetchError' do
        allow(page)
          .to receive(:go_to)
          .and_raise(Ferrum::Error, 'navigation failed')

        expect {
          described_class.fetch_html(url)
        }.to raise_error(
          PriceTracker::Fetcher::FetchError,
          /Ferrum::Error: navigation failed/
        )

        expect(browser).to have_received(:quit)
      end
    end
  end
end
