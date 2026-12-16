module PriceTracker
  module Markets
    class Amazonbr
      extend Defaults

      PRICE_SELECTOR = '#corePriceDisplay_desktop_feature_div > div.a-section.a-spacing-none.aok-align-center > span.a-text-normal > span > span.a-offscreen'.freeze

      def self.store_name = 'Amazon Brasil'
      def self.host = 'www.amazon.com.br'
      def self.cookie = ''

      def self.available?(html)
        document = Nokogiri::HTML(html)
        !document.at_css(PRICE_SELECTOR).nil?
      end

      def self.price_cents(html)
        node = Nokogiri::HTML(html).at_css(PRICE_SELECTOR)

        raise ParseError, 'price element not found' if node.nil?

        cents = node.text.gsub(/\D/, '').to_i
        raise ParseError, "invalid price: #{node.text.inspect}" if cents.zero?

        cents
      end
    end
  end
end
