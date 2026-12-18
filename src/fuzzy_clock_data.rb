#!/usr/bin/ruby
# frozen_string_literal: true

require "bundler/inline"

gemfile do
  source "https://rubygems.org"
  gem "erb"
  gem "dotenv"
  gem "open-weather-ruby-client"
  gem "activesupport"
end

require "dotenv/load"
require "active_support"
require "active_support/core_ext"
require "active_support/cache"

class CachedData
  attr_reader :data

  def initialize(cache_path:)
    @data = {}
    ActiveSupport::Cache.format_version = 7.1
    @cache = ActiveSupport::Cache::FileStore.new(cache_path)
  end

  def value(key, expires_in: 15.minutes)
    begin
      @data[key.to_s] = @cache.fetch(key, expires_in: expires_in) do
        puts "Refreshing '#{ key }'"
        yield
      end
    rescue => e
      puts "Error getting '#{ key }': #{e}"
      @data[key.to_s] = ""
    end
  end
end

class StarlarkFileWriter
  class Context
    attr_reader :data

    def initialize(data)
      @data = data
    end

    def data_as_starlark_dict
      "{ #{ data.map { |k, v| "\"#{k}\": \"#{v}\"" }.join(", ") } }"
    end

    def get_binding
      binding
    end
  end

  def erb_filename = File.join(File.dirname(__FILE__), "fuzzy_clock_data.star.erb")
  def output_filename = File.join(File.dirname(__FILE__), "fuzzy_clock_data.star")

  def write(data)
    result = ERB.new(File.read(erb_filename)).result(Context.new(data).get_binding)
    File.write(output_filename, result)
  end
end

cache = CachedData.new(cache_path: File.join(File.dirname(__FILE__), "../tmp/cache"))

weather_client = OpenWeather::Client.new(api_key: ENV["OPEN_WEATHER_API_KEY"])

# Fetch the temperature
cache.value("temperature", expires_in: 15.minutes) do
  weather_response = weather_client.current_weather(city: "Ottawa", units: "metric")
  weather_response.main.temp.round.to_s
end

# timezone is required, and this generated time allows showing an error state for stale clock
timezone = "America/Toronto"
cache.data["timezone"] = timezone
cache.data["timestamp"] = Time.now.in_time_zone(timezone).to_i.to_s

# Write the file with the data
writer = StarlarkFileWriter.new
puts "Writing '#{ writer.output_filename }' with DATA = #{cache.data}"
writer.write(cache.data)

puts "Done"
