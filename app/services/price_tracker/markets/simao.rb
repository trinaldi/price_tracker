module PriceTracker
  module Markets
    class Simao
      extend Defaults

      PRICE_SELECTOR = '#variacaoPreco'.freeze
      NOT_AVAILABLE_SELECTOR = '.botao-nao_indisponivel'.freeze

      def self.store_name = 'Simão Doces'
      def self.host = 'www.simaodoces.com.br'
      def self.cookie = 'LOJA=1106817'

      def self.available?(html)
        document = Nokogiri::HTML(html)

        return false if document.at_css(NOT_AVAILABLE_SELECTOR)

        true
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
