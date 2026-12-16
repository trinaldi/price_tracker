module PriceTracker
  module Markets
    class UnknownMarket < StandardError; end
    class ConfigError < StandardError; end
    class ParseError < StandardError; end

    def self.all
      [ Amazonbr, Simao, Jauserve, Furlanetti, TendaAtacado, Central ]
    end

    def self.for(url)
      host = URI.parse(url).host
      all.find { |market| market.host == host } or
        raise UnknownMarket, "no market for #{host}"
    end
  end
end
